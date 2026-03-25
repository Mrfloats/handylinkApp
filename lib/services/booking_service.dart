import 'package:cloud_firestore/cloud_firestore.dart';
import 'payment_service.dart';

class BookingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final PaymentService _paymentService = PaymentService();

  // Create a new booking request
  Future<void> createBooking({
    required String clientId,
    required String providerId,
    required String providerName,
    required String serviceName,
    required String description,
    required DateTime date,
    required double amount,
  }) async {
    final bookingRef = _db.collection('bookings').doc();
    final bookingId = bookingRef.id;

    await _db.runTransaction((transaction) async {
      await _paymentService.holdFundsInEscrow(
        db: _db,
        transaction: transaction,
        clientId: clientId,
        providerId: providerId,
        bookingId: bookingId,
        amount: amount,
      );

      final Map<String, dynamic> data = {
        'clientId': clientId,
        'providerId': providerId,
        'providerName': providerName,
        'serviceName': serviceName,
        'description': description,
        'date': Timestamp.fromDate(date),
        'status': 'pending',
        'isReviewed': false,
        'amount': amount,
        'timestamp': FieldValue.serverTimestamp(),
      };
      
      transaction.set(bookingRef, data);
    });
  }

  // Stream of bookings for a specific client
  Stream<QuerySnapshot> getClientBookings(String clientId) {
    return _db
        .collection('bookings')
        .where('clientId', isEqualTo: clientId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Stream of bookings for a specific provider
  Stream<QuerySnapshot> getProviderBookings(String providerId) {
    return _db
        .collection('bookings')
        .where('providerId', isEqualTo: providerId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Update booking status (e.g., pending -> accepted/rejected/completed)
  Future<void> updateBookingStatus(String bookingId, String status) async {
    await _db.collection('bookings').doc(bookingId).update({'status': status});
    
    // Handle financial escrow resolutions
    try {
      if (status == 'completed') {
        await _paymentService.releaseFundsToProvider(bookingId);
      } else if (status == 'cancelled' || status == 'rejected') {
        await _paymentService.refundFundsToClient(bookingId);
      }
    } catch (e) {
      print("Escrow update failed: $e");
    }
  }

  // Mark a booking as reviewed
  Future<void> markBookingAsReviewed(String bookingId) async {
    await _db.collection('bookings').doc(bookingId).update({'isReviewed': true});
  }
}

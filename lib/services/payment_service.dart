import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> topUpWallet(String uid, double amount) async {
    final userRef = _db.collection('users').doc(uid);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);
      if (!snapshot.exists) throw Exception("User does not exist");
      final currentBalance = (snapshot.data()?['walletBalance'] ?? 0).toDouble();
      transaction.update(userRef, {'walletBalance': currentBalance + amount});
    });
  }

  Future<void> holdFundsInEscrow({
    required FirebaseFirestore db,
    required Transaction transaction,
    required String clientId,
    required String providerId,
    required String bookingId,
    required double amount,
  }) async {
    final clientRef = db.collection('users').doc(clientId);
    final escrowRef = db.collection('escrows').doc(bookingId);

    final clientSnapshot = await transaction.get(clientRef);
    if (!clientSnapshot.exists) throw Exception("Client does not exist");
    
    final currentBalance = (clientSnapshot.data()?['walletBalance'] ?? 0).toDouble();
    if (currentBalance < amount) {
      throw Exception("Insufficient funds. Please top up your wallet.");
    }

    // Deduct from client
    transaction.update(clientRef, {'walletBalance': currentBalance - amount});

    // Create escrow document
    transaction.set(escrowRef, {
      'clientId': clientId,
      'providerId': providerId,
      'bookingId': bookingId,
      'amount': amount,
      'status': 'held',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> releaseFundsToProvider(String bookingId) async {
    final escrowRef = _db.collection('escrows').doc(bookingId);
    
    await _db.runTransaction((transaction) async {
      final escrowSnapshot = await transaction.get(escrowRef);
      if (!escrowSnapshot.exists) throw Exception("Escrow does not exist");
      
      final data = escrowSnapshot.data()!;
      if (data['status'] != 'held') {
        // Already released or refunded, just return silently or throw
        return;
      }
      
      final providerId = data['providerId'];
      final amount = (data['amount'] ?? 0).toDouble();
      final providerRef = _db.collection('users').doc(providerId);

      final providerSnapshot = await transaction.get(providerRef);
      if (!providerSnapshot.exists) throw Exception("Provider does not exist");
      
      final providerBalance = (providerSnapshot.data()?['walletBalance'] ?? 0).toDouble();

      // Update provider balance
      transaction.update(providerRef, {'walletBalance': providerBalance + amount});
      
      // Mark escrow as released
      transaction.update(escrowRef, {
        'status': 'released',
        'releasedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> refundFundsToClient(String bookingId) async {
    final escrowRef = _db.collection('escrows').doc(bookingId);
    
    await _db.runTransaction((transaction) async {
      final escrowSnapshot = await transaction.get(escrowRef);
      if (!escrowSnapshot.exists) throw Exception("Escrow does not exist");
      
      final data = escrowSnapshot.data()!;
      if (data['status'] != 'held') {
        return; // Already processed
      }
      
      final clientId = data['clientId'];
      final amount = (data['amount'] ?? 0).toDouble();
      final clientRef = _db.collection('users').doc(clientId);

      final clientSnapshot = await transaction.get(clientRef);
      if (!clientSnapshot.exists) throw Exception("Client does not exist");
      
      final clientBalance = (clientSnapshot.data()?['walletBalance'] ?? 0).toDouble();

      // Update client balance
      transaction.update(clientRef, {'walletBalance': clientBalance + amount});
      
      // Mark escrow as refunded
      transaction.update(escrowRef, {
        'status': 'refunded',
        'refundedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}

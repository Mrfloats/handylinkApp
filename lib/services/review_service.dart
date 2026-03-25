import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Add a review and update provider's average rating using a transaction
  Future<void> addReview({
    required String providerId,
    required String clientId,
    required String clientName,
    required double rating,
    required String comment,
    required String bookingId,
  }) async {
    final reviewRef = _db.collection('reviews').doc();
    final providerRef = _db.collection('users').doc(providerId);

    final reviewData = {
      'providerId': providerId,
      'clientId': clientId,
      'clientName': clientName,
      'rating': rating,
      'comment': comment,
      'bookingId': bookingId,
      'timestamp': FieldValue.serverTimestamp(),
    };

    try {
      await _db.runTransaction((transaction) async {
        // 1. Get current provider data
        DocumentSnapshot providerSnapshot = await transaction.get(providerRef);
        if (!providerSnapshot.exists) {
          throw Exception("Provider does not exist!");
        }

        Map<String, dynamic> data =
            providerSnapshot.data() as Map<String, dynamic>;
        int currentTotalReviews = data['totalReviews'] ?? 0;
        double currentAverageRating = (data['rating'] ?? 0).toDouble();

        // 2. Calculate new averages
        double newTotalRatingScore =
            (currentAverageRating * currentTotalReviews) + rating;
        int newTotalReviews = currentTotalReviews + 1;
        double newAverageRating = newTotalRatingScore / newTotalReviews;

        // 3. Perform writes
        transaction.set(reviewRef, reviewData);
        transaction.update(providerRef, {
          'rating': double.parse(newAverageRating.toStringAsFixed(1)),
          'totalReviews': newTotalReviews,
        });
      });
    } catch (e) {
      throw Exception('Failed to add review: $e');
    }
  }

  // Check whether a booking has already been reviewed (prevents duplicates)
  Future<bool> hasReviewedBooking(String bookingId) async {
    final query = await _db
        .collection('reviews')
        .where('bookingId', isEqualTo: bookingId)
        .limit(1)
        .get();
    return query.docs.isNotEmpty;
  }

  // Stream of reviews for a specific provider
  Stream<QuerySnapshot> getProviderReviews(String providerId) {
    return _db
        .collection('reviews')
        .where('providerId', isEqualTo: providerId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }
}

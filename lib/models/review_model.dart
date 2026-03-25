import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String id;
  final String providerId;
  final String clientId;
  final String clientName;
  final double rating;
  final String comment;
  final String bookingId;
  final DateTime timestamp;

  Review({
    required this.id,
    required this.providerId,
    required this.clientId,
    required this.clientName,
    required this.rating,
    required this.comment,
    required this.bookingId,
    required this.timestamp,
  });

  factory Review.fromMap(String id, Map<String, dynamic> data) {
    return Review(
      id: id,
      providerId: data['providerId'] ?? '',
      clientId: data['clientId'] ?? '',
      clientName: data['clientName'] ?? 'Anonymous Client',
      rating: (data['rating'] ?? 0).toDouble(),
      comment: data['comment'] ?? '',
      bookingId: data['bookingId'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'providerId': providerId,
      'clientId': clientId,
      'clientName': clientName,
      'rating': rating,
      'comment': comment,
      'bookingId': bookingId,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}

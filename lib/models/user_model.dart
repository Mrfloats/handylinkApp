class AppUser {
  final String uid;
  final String name;
  final String email;
  final String role;
  final double rating;
  final int totalReviews;
  final double? latitude;
  final double? longitude;
  final String? profileImageUrl;
  final String? nationalIdNumber;
  final String? nationalIdImageUrl;
  final bool isVerified;
  final double walletBalance;

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.rating = 0,
    this.totalReviews = 0,
    this.latitude,
    this.longitude,
    this.profileImageUrl,
    this.nationalIdNumber,
    this.nationalIdImageUrl,
    this.isVerified = false,
    this.walletBalance = 0.0,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      name: data['name'],
      email: data['email'],
      role: data['role'],
      rating: (data['rating'] ?? 0).toDouble(),
      totalReviews: data['totalReviews'] ?? 0,
      latitude: data['latitude'],
      longitude: data['longitude'],
      profileImageUrl: data['profileImageUrl'],
      nationalIdNumber: data['nationalIdNumber'],
      nationalIdImageUrl: data['nationalIdImageUrl'],
      isVerified: data['isVerified'] ?? false,
      walletBalance: (data['walletBalance'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'role': role,
      'rating': rating,
      'totalReviews': totalReviews,
      'latitude': latitude,
      'longitude': longitude,
      'profileImageUrl': profileImageUrl,
      'nationalIdNumber': nationalIdNumber,
      'nationalIdImageUrl': nationalIdImageUrl,
      'isVerified': isVerified,
      'walletBalance': walletBalance,
    };
  }
}
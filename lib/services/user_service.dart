import 'package:cloud_firestore/cloud_firestore.dart';
import 'imgbb_service.dart';

class UserService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stream of user profile data
  Stream<DocumentSnapshot> getUserProfile(String uid) {
    return _db.collection('users').doc(uid).snapshots();
  }

  // Update multiple fields for a user profile
  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    try {
      await _db.collection('users').doc(uid).update(data);
    } catch (e) {
      // If the document doesn't exist yet, we might want to set it instead of update.
      // But based on AuthService.register, the doc should always exist.
      rethrow;
    }
  }
  // Submit National ID for verification
  Future<void> submitNationalId(String uid, String idNumber) async {
    await updateUserProfile(uid, {
      'nationalIdNumber': idNumber,
      'isVerified': true,
    });
  }
}

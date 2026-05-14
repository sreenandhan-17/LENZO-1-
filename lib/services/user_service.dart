import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  static const String _collection = 'users';

  /// Get the current user's profile data
  Future<UserModel?> getUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _firestore.collection(_collection).doc(user.uid).get();
    if (!doc.exists) return null;

    return UserModel.fromFirestore(doc);
  }

  /// Create or update user profile
  Future<void> saveUserProfile(UserModel user) async {
    final userDoc = _auth.currentUser;
    if (userDoc == null) throw Exception('No user signed in');

    await _firestore
        .collection(_collection)
        .doc(userDoc.uid)
        .set(user.toFirestore());
  }

  /// Increment success scan count
  Future<void> incrementSuccessCount() async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection(_collection).doc(user.uid).update({
      'successCount': FieldValue.increment(1),
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  /// Increment failure scan count
  Future<void> incrementFailureCount() async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection(_collection).doc(user.uid).update({
      'failureCount': FieldValue.increment(1),
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  /// Reset scan counts
  Future<void> resetScanCounts() async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection(_collection).doc(user.uid).update({
      'successCount': 0,
      'failureCount': 0,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  /// Update username
  Future<void> updateUsername(String username) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection(_collection).doc(user.uid).update({
      'username': username,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }
}
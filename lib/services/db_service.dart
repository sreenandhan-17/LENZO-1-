import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/scan_result.dart';
import '../utils/constants.dart';

class DbService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Save a scan result to Firestore
  Future<String> saveScanResult(ScanResult result) async {
    try {
      final docRef = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(result.userId)
          .collection(AppConstants.historyCollection)
          .add(result.toFirestore());
      debugPrint('✅ Scan result saved: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      debugPrint('❌ Failed to save scan result: $e');
      throw 'Failed to save scan result. Please try again.';
    }
  }

  /// Get scan history for a user, ordered by date (newest first)
  Stream<List<ScanResult>> getScanHistory(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.historyCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ScanResult.fromFirestore(doc))
              .where((result) => !result.isDeleted)
              .toList(),
        );
  }

  /// Get scan history filtered by mode
  Stream<List<ScanResult>> getScanHistoryByMode(String userId, String mode) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.historyCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ScanResult.fromFirestore(doc))
              .where((result) => !result.isDeleted && result.mode == mode)
              .toList(),
        );
  }

  /// Move a scan result to trash (Recently Deleted)
  Future<void> moveToTrash(String userId, String scanId) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .collection(AppConstants.historyCollection)
          .doc(scanId)
          .update({
            'isDeleted': true,
            'deletedAt': FieldValue.serverTimestamp(),
          });
      debugPrint('✅ Scan result moved to trash: $scanId');
    } catch (e) {
      debugPrint('❌ Failed to move to trash: $e');
      throw 'Failed to delete scan result.';
    }
  }

  /// Permanently delete a scan result
  Future<void> permanentlyDeleteScanResult(String userId, String scanId) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .collection(AppConstants.historyCollection)
          .doc(scanId)
          .delete();
      debugPrint('✅ Scan result permanently deleted: $scanId');
    } catch (e) {
      debugPrint('❌ Failed to permanently delete scan result: $e');
      throw 'Failed to permanently delete scan result.';
    }
  }

  /// Restore a scan result from trash
  Future<void> restoreScanResult(String userId, String scanId) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .collection(AppConstants.historyCollection)
          .doc(scanId)
          .update({
            'isDeleted': false,
            'deletedAt': FieldValue.delete(),
          });
      debugPrint('✅ Scan result restored: $scanId');
    } catch (e) {
      debugPrint('❌ Failed to restore scan result: $e');
      throw 'Failed to restore scan result.';
    }
  }

  /// Get recently deleted scan history
  Stream<List<ScanResult>> getRecentlyDeleted(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.historyCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ScanResult.fromFirestore(doc))
              .where((result) => result.isDeleted)
              .toList(),
        );
  }

  /// Cleanup old scan results (older than 30 days)
  /// This runs client-side on app launch
  Future<int> cleanupOldResults(String userId) async {
    try {
      final cutoffDate = DateTime.now().subtract(
        const Duration(days: AppConstants.historyRetentionDays),
      );

      final querySnapshot = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .collection(AppConstants.historyCollection)
          .where('createdAt', isLessThan: Timestamp.fromDate(cutoffDate))
          .get();

      int deletedCount = 0;
      final batch = _firestore.batch();
      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
        deletedCount++;
      }

      if (deletedCount > 0) {
        await batch.commit();
        debugPrint('🧹 Cleaned up $deletedCount old scan results');
      }

      return deletedCount;
    } catch (e) {
      debugPrint('❌ Cleanup failed: $e');
      return 0;
    }
  }

  /// Save user profile data on first login
  Future<void> saveUserProfile({
    required String userId,
    required String email,
    String? displayName,
    String? photoUrl,
  }) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .set({
            'email': email,
            'displayName': displayName ?? '',
            'photoUrl': photoUrl ?? '',
            'createdAt': FieldValue.serverTimestamp(),
            'lastLogin': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('❌ Failed to save user profile: $e');
    }
  }

  /// Update last login timestamp
  Future<void> updateLastLogin(String userId) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .update({'lastLogin': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint('❌ Failed to update last login: $e');
    }
  }

  /// Update the user's profile picture URL.
  Future<void> updateUserPhotoUrl({
    required String userId,
    required String photoUrl,
  }) async {
    try {
      await _firestore.collection(AppConstants.usersCollection).doc(userId).set(
        {'photoUrl': photoUrl, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Failed to update user photo URL: $e');
      throw 'Failed to save profile picture. Please try again.';
    }
  }

  /// Get total scan count for a user
  Future<int> getScanCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .collection(AppConstants.historyCollection)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      return 0;
    }
  }
}

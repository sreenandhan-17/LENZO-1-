import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  String username;
  int successCount;
  int failureCount;
  DateTime? lastUpdated;

  UserModel({
    required this.uid,
    required this.email,
    required this.username,
    this.successCount = 0,
    this.failureCount = 0,
    this.lastUpdated,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      username: data['username'] ?? '',
      successCount: data['successCount'] ?? 0,
      failureCount: data['failureCount'] ?? 0,
      lastUpdated: (data['lastUpdated'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'username': username,
      'successCount': successCount,
      'failureCount': failureCount,
      'lastUpdated': FieldValue.serverTimestamp(),
    };
  }
}
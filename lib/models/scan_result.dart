import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/constants.dart';

class ScanResult {
  final String id;
  final String userId;
  final String mode;
  final String imageUrl;
  final String result;
  final String title;
  final DateTime createdAt;
  final bool isDeleted;

  ScanResult({
    required this.id,
    required this.userId,
    required this.mode,
    required this.imageUrl,
    required this.result,
    required this.title,
    required this.createdAt,
    this.isDeleted = false,
  });

  factory ScanResult.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ScanResult(
      id: doc.id,
      userId: data['userId'] ?? '',
      mode: data['mode'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      result: data['result'] ?? '',
      title: data['title'] ?? 'Scan Result',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isDeleted: data['isDeleted'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'mode': mode,
      'imageUrl': imageUrl,
      'result': result,
      'title': title,
      'createdAt': Timestamp.fromDate(createdAt),
      'isDeleted': isDeleted,
    };
  }

  /// Returns a human-readable mode label.
  String get modeLabel {
    switch (mode) {
      case AppConstants.modeGeneral:
        return 'General';
      case AppConstants.modeNature:
        return 'Nature';
      case AppConstants.modeFood:
        return 'Food';
      case AppConstants.modeBooks:
        return 'Books';
      case AppConstants.modeNotes:
        return 'Smart Notes';
      default:
        return 'Scan';
    }
  }

  /// Returns a short preview of the result text.
  String get preview {
    if (result.length <= 100) return result;
    return '${result.substring(0, 100)}...';
  }
}

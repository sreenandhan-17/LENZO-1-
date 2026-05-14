import 'dart:math' as math;

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';

import '../utils/constants.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Uuid _uuid = const Uuid();

  /// Compress image bytes before upload.
  /// Returns compressed JPEG bytes when the image can be decoded.
  Future<Uint8List> compressImage(Uint8List imageBytes) async {
    try {
      final decodedImage = img.decodeImage(imageBytes);
      if (decodedImage == null) {
        debugPrint('Compression skipped: image format could not be decoded');
        return imageBytes;
      }

      final orientedImage = img.bakeOrientation(decodedImage);
      final resizedImage = _resizeToFit(orientedImage);
      final compressedBytes = Uint8List.fromList(
        img.encodeJpg(resizedImage, quality: AppConstants.compressQuality),
      );

      if (compressedBytes.isEmpty) {
        debugPrint('Compression returned empty bytes, using original bytes');
        return imageBytes;
      }

      final compressionRatio =
          ((1 - compressedBytes.length / imageBytes.length) * 100)
              .toStringAsFixed(1);
      debugPrint(
        'Image compressed: ${imageBytes.length} -> ${compressedBytes.length} bytes '
        '($compressionRatio% reduction)',
      );

      return compressedBytes;
    } catch (e) {
      debugPrint('Compression failed, using original: $e');
      return imageBytes;
    }
  }

  img.Image _resizeToFit(img.Image source) {
    final maxWidth = AppConstants.compressMaxWidth;
    final maxHeight = AppConstants.compressMaxHeight;

    if (source.width <= maxWidth && source.height <= maxHeight) {
      return source;
    }

    final scale = math.min(maxWidth / source.width, maxHeight / source.height);
    final width = math.max(1, (source.width * scale).round());
    final height = math.max(1, (source.height * scale).round());

    return img.copyResize(
      source,
      width: width,
      height: height,
      interpolation: img.Interpolation.average,
    );
  }

  /// Upload image to Firebase Storage.
  /// Returns the download URL.
  Future<String> uploadImage({
    required Uint8List imageBytes,
    required String userId,
  }) async {
    try {
      final fileName = '${_uuid.v4()}.jpg';
      final ref = _storage
          .ref()
          .child(AppConstants.storageScanImages)
          .child(userId)
          .child(fileName);

      final uploadTask = ref.putData(
        imageBytes,
        SettableMetadata(
          contentType: 'image/jpeg',
          customMetadata: {
            'uploadedBy': userId,
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      debugPrint('Image uploaded: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      debugPrint('Upload failed: $e');
      throw 'Failed to upload image. Please check your connection.';
    }
  }

  /// Upload a profile image to Firebase Storage.
  /// Returns the download URL.
  Future<String> uploadProfileImage({
    required Uint8List imageBytes,
    required String userId,
  }) async {
    try {
      final fileName =
          'avatar_${DateTime.now().millisecondsSinceEpoch}_${_uuid.v4()}.jpg';
      final ref = _storage
          .ref()
          .child(AppConstants.storageProfileImages)
          .child(userId)
          .child(fileName);

      final uploadTask = ref.putData(
        imageBytes,
        SettableMetadata(
          contentType: 'image/jpeg',
          customMetadata: {
            'uploadedBy': userId,
            'uploadedAt': DateTime.now().toIso8601String(),
            'purpose': 'profile_photo',
          },
        ),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      debugPrint('Profile image uploaded: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      debugPrint('Profile image upload failed: $e');
      throw 'Failed to upload profile picture. Please check your connection.';
    }
  }

  /// Compress and upload a profile image.
  Future<String> compressAndUploadProfileImage({
    required Uint8List imageBytes,
    required String userId,
  }) async {
    final compressed = await compressImage(imageBytes);
    return uploadProfileImage(imageBytes: compressed, userId: userId);
  }

  /// Delete an image from Firebase Storage by URL.
  Future<void> deleteImage(String imageUrl) async {
    try {
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete();
      debugPrint('Image deleted');
    } catch (e) {
      debugPrint('Failed to delete image: $e');
    }
  }

  /// Compress and upload image in one step.
  /// Returns (downloadUrl, compressedBytes).
  Future<(String, Uint8List)> compressAndUpload({
    required Uint8List imageBytes,
    required String userId,
  }) async {
    final compressed = await compressImage(imageBytes);
    final url = await uploadImage(imageBytes: compressed, userId: userId);
    return (url, compressed);
  }
}

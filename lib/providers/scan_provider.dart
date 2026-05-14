import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/scan_result.dart';
import '../models/user.dart';
import '../services/gemini_service.dart';
import '../services/storage_service.dart';
import '../services/db_service.dart';
import '../services/user_service.dart';
import '../utils/constants.dart';

enum ScanState { idle, compressing, uploading, analyzing, complete, error }

class ScanProvider extends ChangeNotifier {
  final GeminiService _geminiService;
  final StorageService _storageService;
  final DbService _dbService;
  final UserService _userService = UserService();

  ScanProvider({
    required GeminiService geminiService,
    required StorageService storageService,
    required DbService dbService,
  }) : _geminiService = geminiService,
        _storageService = storageService,
        _dbService = dbService;

  // ─── State ────────────────────────────────────────────
  ScanState _state = ScanState.idle;
  String _selectedMode = AppConstants.modeGeneral;
  String _resultText = '';
  String _errorMessage = '';
  ScanResult? _lastResult;

  // ─── Getters ──────────────────────────────────────────
  ScanState get state => _state;
  String get selectedMode => _selectedMode;
  String get resultText => _resultText;
  String get errorMessage => _errorMessage;
  ScanResult? get lastResult => _lastResult;
  bool get isProcessing =>
      _state == ScanState.compressing ||
      _state == ScanState.uploading ||
      _state == ScanState.analyzing;

  String get stateMessage {
    switch (_state) {
      case ScanState.compressing:
        return 'Compressing image...';
      case ScanState.uploading:
        return 'Uploading image...';
      case ScanState.analyzing:
        return 'AI is analyzing...';
      case ScanState.complete:
        return 'Analysis complete!';
      case ScanState.error:
        return _errorMessage;
      default:
        return '';
    }
  }

  // ─── Actions ──────────────────────────────────────────
  void setMode(String mode) {
    _selectedMode = mode;
    notifyListeners();
  }

  void reset() {
    _state = ScanState.idle;
    _resultText = '';
    _errorMessage = '';
    _lastResult = null;
    notifyListeners();
  }

  /// Full pipeline: compress → upload → analyze → save
  Future<ScanResult?> processImage(Uint8List imageBytes) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _errorMessage = 'You must be signed in to scan.';
      _state = ScanState.error;
      notifyListeners();
      return null;
    }

    String imageUrl = '';
    String result = '';
    Uint8List? compressed;

    try {
      // Step 1: Compress
      _state = ScanState.compressing;
      notifyListeners();
      compressed = await _storageService.compressImage(imageBytes);

      // Step 2: Upload to Firebase Storage
      _state = ScanState.uploading;
      notifyListeners();
      try {
        imageUrl = await _storageService.uploadImage(
          imageBytes: compressed,
          userId: user.uid,
        );
      } catch (uploadError) {
        debugPrint('⚠️ Image upload failed, proceeding with local bytes: $uploadError');
      }

      // Step 3: Analyze with Gemini
      _state = ScanState.analyzing;
      notifyListeners();
      result = await _geminiService.processImage(
        imageBytes: compressed,
        mode: _selectedMode,
      );
      _resultText = result;

      // Step 4: Generate title and save to Firestore
      final title = await _geminiService.generateTitle(
        result: result,
        mode: _selectedMode,
      );

      final scanResult = ScanResult(
        id: '',
        userId: user.uid,
        mode: _selectedMode,
        imageUrl: imageUrl,
        result: result,
        title: title,
        createdAt: DateTime.now(),
      );

      // Step 5: Save to DB
      try {
        final docId = await _dbService.saveScanResult(scanResult);
        _lastResult = ScanResult(
          id: docId,
          userId: scanResult.userId,
          mode: scanResult.mode,
          imageUrl: scanResult.imageUrl,
          result: scanResult.result,
          title: scanResult.title,
          createdAt: scanResult.createdAt,
        );
      } catch (dbError) {
        debugPrint('⚠️ DB save failed: $dbError');
        _lastResult = scanResult;
      }

       _state = ScanState.complete;
       notifyListeners();
       // Update success count
       _userService.incrementSuccessCount().catchError((e) => debugPrint('Failed to increment success count: $e'));
       return _lastResult;
     } catch (e) {
       debugPrint('❌ Process error: $e');
       _errorMessage = e.toString();
       _state = ScanState.error;
       // Update failure count
       _userService.incrementFailureCount().catchError((err) => debugPrint('Failed to increment failure count: $err'));
       notifyListeners();
       return null;
    }
  }
}

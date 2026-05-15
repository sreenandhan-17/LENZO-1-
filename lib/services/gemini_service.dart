import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../utils/constants.dart';

class GeminiService {
  GenerativeModel? _model;
  String? _modelName;

  /// Initialize the Gemini model
  void initialize() {
    // Ensure dotenv is loaded
    if (!dotenv.isInitialized) {
      debugPrint('🔄 Loading dotenv file...');
      try {
        dotenv.load(fileName: '.env');
        debugPrint('✅ Dotenv loaded successfully');
      } catch (e) {
        debugPrint('❌ Failed to load dotenv: $e');
      }
    }

    String apiKey = '';
    if (dotenv.isInitialized) {
      apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
      debugPrint('🔍 API key retrieved from dotenv: ${apiKey.isNotEmpty ? "[SET]" : "[EMPTY]"}');
    } else {
      debugPrint('❌ Dotenv not initialized');
    }

    if (apiKey.isEmpty) {
      debugPrint('⚠️ GEMINI_API_KEY not set or empty in .env file');
      return;
    }

    if (apiKey == 'YOUR_GEMINI_API_KEY_HERE') {
      debugPrint('⚠️ Please replace YOUR_GEMINI_API_KEY_HERE with your actual Gemini API key');
      return;
    }

    // Verify key loading (only log first/last chars for safety)
    if (apiKey.length >= 9) {
      final maskedKey = "${apiKey.substring(0, 5)}...${apiKey.substring(apiKey.length - 4)}";
      debugPrint('🔑 API Key loaded: $maskedKey (length: ${apiKey.length})');
    } else {
      debugPrint('🔑 API Key loaded: [TOO_SHORT] (length: ${apiKey.length})');
    }

    // Get model name from environment variable with fallback
    _modelName = dotenv.env['GEMINI_MODEL'] ?? 'gemini-1.5-flash';
    debugPrint('🤖 Using Gemini model: $_modelName');

    try {
      _model = GenerativeModel(
        model: _modelName!, // Using null-assertion operator since we have a fallback
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 2048,
        ),
      );
      debugPrint('✅ Gemini $_modelName initialized successfully');
    } catch (e) {
      debugPrint('❌ Failed to initialize Gemini model: $e');
      _model = null;
      rethrow;
    }
  }

  /// Check if the model is ready
  bool get isReady => _model != null;

  /// Process an image with the specified scan mode
  /// Returns the AI-generated analysis text
  Future<String> processImage({
    required Uint8List imageBytes,
    required String mode,
  }) async {
    if (_model == null) {
      throw 'Gemini AI is not initialized. Please check your API key.';
    }

    final prompt = AppConstants.geminiPrompts[mode];
    if (prompt == null) {
      throw 'Invalid scan mode: $mode';
    }

    try {
      final content = [
        Content.multi([TextPart(prompt), DataPart('image/jpeg', imageBytes)]),
      ];

      final response = await _model!.generateContent(content);
      final text = response.text;

      if (text == null || text.isEmpty) {
        throw 'No response received from AI. Please try again.';
      }

      return text;
    } catch (e) {
      debugPrint('Gemini Error: $e');
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('api key') || errorStr.contains('authentication')) {
        throw 'Invalid API key. Please check your Gemini API key in .env file.';
      }
      if (errorStr.contains('quota')) {
        throw 'API quota exceeded. Please try again later.';
      }
      if (errorStr.contains('safety')) {
        throw 'Image flagged by safety filters. Please try another image.';
      }
       if (errorStr.contains('not found') || errorStr.contains('404')) {
         throw 'Model not found. Please check if $_modelName is available for your API key.';
       }
       if (errorStr.contains('permission denied') || errorStr.contains('403')) {
         throw 'Permission denied. Your API key may not have access to the $_modelName model.';
       }
      throw 'Analysis failed: ${e.toString().split('\n').first}';
    }
  }

  /// Generate a short title from the result for history display
  Future<String> generateTitle({
    required String result,
    required String mode,
  }) async {
    // Extract a title from the result without another API call
    final lines = result.split('\n').where((l) => l.trim().isNotEmpty).toList();
    for (final line in lines) {
      // Look for the identification/title line
      if (line.contains('**Identification**') ||
          line.contains('**Overview**') ||
          line.contains('**Dish/Food**') ||
          line.contains('**Title**') ||
          line.contains('**Extracted Content**')) {
        final match = RegExp(r'\*\*.*?\*\*:?\s*(.+)').firstMatch(line);
        if (match != null) {
          String title = match.group(1)?.trim() ?? 'Scan Result';
          // Remove markdown formatting
          title = title.replaceAll(RegExp(r'[\[\]\(\)*_]'), '').trim();
          if (title.length > 50) title = '${title.substring(0, 47)}...';
          return title;
        }
      }
    }

    // Fallback: Use mode-based default title
    switch (mode) {
      case AppConstants.modeGeneral:
        return 'General Scan';
      case AppConstants.modeNature:
        return 'Nature Scan';
      case AppConstants.modeFood:
        return 'Food Scan';
      case AppConstants.modeBooks:
        return 'Book Scan';
      case AppConstants.modeNotes:
        return 'Smart Notes';
      default:
        return 'Scan Result';
    }
  }
}
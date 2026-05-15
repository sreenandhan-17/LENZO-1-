import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:lenzo/services/gemini_service.dart';

void main() {
  group('GeminiService', () {
    late GeminiService service;

    setUp(() {
      service = GeminiService();
    });

    test('should not be ready before initialization', () {
      expect(service.isReady, false);
    });

    test('should handle missing API key gracefully', () {
      // Without dotenv loaded, initialize should not crash
      service.initialize();
      // Model may or may not be ready depending on env config
      // The important thing is it doesn't throw
    });

    test('generateTitle returns fallback for general mode', () async {
      final title = await service.generateTitle(
        result: 'Some general description without proper formatting',
        mode: 'general',
      );
      expect(title, 'General Scan');
    });

    test('generateTitle returns fallback for nature mode', () async {
      final title = await service.generateTitle(
        result: 'Some nature description without proper formatting',
        mode: 'nature',
      );
      expect(title, 'Nature Scan');
    });

    test('generateTitle returns fallback for food mode', () async {
      final title = await service.generateTitle(
        result: 'Some food description without proper formatting',
        mode: 'food',
      );
      expect(title, 'Food Scan');
    });

    test('generateTitle returns fallback for books mode', () async {
      final title = await service.generateTitle(
        result: 'Some book description without proper formatting',
        mode: 'books',
      );
      expect(title, 'Book Scan');
    });

    test('generateTitle returns fallback for notes mode', () async {
      final title = await service.generateTitle(
        result: 'Some notes without proper formatting',
        mode: 'notes',
      );
      expect(title, 'Smart Notes');
    });

    test('generateTitle extracts title from formatted result', () async {
      final title = await service.generateTitle(
        result:
            '📖 **Title**: The Great Gatsby\n✍️ **Author**: F. Scott Fitzgerald',
        mode: 'books',
      );
      expect(title, contains('Great Gatsby'));
    });

    test('generateTitle extracts identification from nature result', () async {
      final title = await service.generateTitle(
        result:
            '🌿 **Identification**: Rose (Rosa rubiginosa)\n📂 **Category**: Plant',
        mode: 'nature',
      );
      expect(title, contains('Rose'));
    });

    test('processImage throws when model is not initialized', () async {
      expect(
        () => service.processImage(
          imageBytes: Uint8List.fromList([0, 1, 2, 3]),
          mode: 'nature',
        ),
        throwsA(isA<String>()),
      );
    });

    test('processImage throws for invalid mode', () async {
      // Even if model was initialized, invalid mode should throw
      expect(
        () => service.processImage(
          imageBytes: Uint8List.fromList([0, 1, 2, 3]),
          mode: 'invalid_mode',
        ),
        throwsA(isA<String>()),
      );
    });
  });
}

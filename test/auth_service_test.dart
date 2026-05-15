import 'package:flutter_test/flutter_test.dart';
import 'package:lenzo/utils/constants.dart';

void main() {
  group('AppConstants', () {
    test('has all scan modes', () {
      expect(AppConstants.modeGeneral, 'general');
      expect(AppConstants.modeNature, 'nature');
      expect(AppConstants.modeFood, 'food');
      expect(AppConstants.modeBooks, 'books');
      expect(AppConstants.modeNotes, 'notes');
    });

    test('has Gemini prompts for all modes', () {
      expect(AppConstants.geminiPrompts.containsKey('general'), true);
      expect(AppConstants.geminiPrompts.containsKey('nature'), true);
      expect(AppConstants.geminiPrompts.containsKey('food'), true);
      expect(AppConstants.geminiPrompts.containsKey('books'), true);
      expect(AppConstants.geminiPrompts.containsKey('notes'), true);
    });

    test('prompts are non-empty', () {
      for (final prompt in AppConstants.geminiPrompts.values) {
        expect(prompt.isNotEmpty, true);
      }
    });

    test('history retention is 30 days', () {
      expect(AppConstants.historyRetentionDays, 30);
    });

    test('compression quality is reasonable', () {
      expect(AppConstants.compressQuality, greaterThan(0));
      expect(AppConstants.compressQuality, lessThanOrEqualTo(100));
    });
  });
}

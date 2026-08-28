import 'package:flutter_test/flutter_test.dart';
import 'package:translation_app/features/history/domain/history_entry.dart';

void main() {
  HistoryEntry entryAt(DateTime timestamp) {
    return HistoryEntry(
      id: 1,
      sourceLanguageCode: 'en',
      targetLanguageCode: 'es',
      sourceText: 'Where is the station?',
      translatedText: '¿Dónde está la estación?',
      createdAt: timestamp,
      isFavorite: false,
    );
  }

  group('HistoryEntry', () {
    test('survives a round trip through a database row', () {
      final HistoryEntry original = entryAt(
        DateTime.fromMillisecondsSinceEpoch(1700000000000),
      ).copyWith(isFavorite: true);

      final HistoryEntry restored = HistoryEntry.fromRow(original.toRow());

      expect(restored.id, original.id);
      expect(restored.sourceText, original.sourceText);
      expect(restored.translatedText, original.translatedText);
      expect(restored.sourceLanguageCode, 'en');
      expect(restored.targetLanguageCode, 'es');
      expect(restored.createdAt, original.createdAt);
      expect(restored.isFavorite, isTrue);
    });

    test('omits a null id so SQLite can assign one', () {
      final HistoryEntry unsaved = HistoryEntry(
        id: null,
        sourceLanguageCode: 'en',
        targetLanguageCode: 'fr',
        sourceText: 'Hello',
        translatedText: 'Bonjour',
        createdAt: DateTime.now(),
        isFavorite: false,
      );
      expect(unsaved.toRow().containsKey('id'), isFalse);
    });

    test('resolves language codes into languages', () {
      final HistoryEntry entry = entryAt(DateTime.now());
      expect(entry.sourceLanguage.name, 'English');
      expect(entry.targetLanguage.name, 'Spanish');
    });

    test('falls back gracefully if a stored code is no longer supported', () {
      final HistoryEntry entry = HistoryEntry(
        id: 1,
        sourceLanguageCode: 'xx',
        targetLanguageCode: 'yy',
        sourceText: 'a',
        translatedText: 'b',
        createdAt: DateTime.now(),
        isFavorite: false,
      );
      // Rendering must not throw just because a code went away.
      expect(entry.sourceLanguage.name, isNotEmpty);
      expect(entry.targetLanguage.name, isNotEmpty);
    });
  });

  group('history sections', () {
    final DateTime now = DateTime(2026, 8, 13, 14, 30);

    test('groups this morning under Today', () {
      final HistorySection section = HistorySectionX.of(
        DateTime(2026, 8, 13, 1),
        now: now,
      );
      expect(section, HistorySection.today);
      expect(section.label, 'Today');
    });

    test('groups late yesterday under Yesterday', () {
      final HistorySection section = HistorySectionX.of(
        DateTime(2026, 8, 12, 23, 59),
        now: now,
      );
      expect(section, HistorySection.yesterday);
    });

    test('groups just before midnight two days ago under Earlier', () {
      final HistorySection section = HistorySectionX.of(
        DateTime(2026, 8, 11, 23, 59),
        now: now,
      );
      expect(section, HistorySection.earlier);
      expect(section.label, 'Earlier');
    });

    test('treats the exact start of today as Today', () {
      final HistorySection section = HistorySectionX.of(
        DateTime(2026, 8, 13),
        now: now,
      );
      expect(section, HistorySection.today);
    });
  });
}

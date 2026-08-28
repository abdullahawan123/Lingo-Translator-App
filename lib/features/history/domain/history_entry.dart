import 'package:flutter/foundation.dart';

import '../../../services/translation/language.dart';
import '../../../services/translation/language_catalog.dart';

/// One saved translation.
@immutable
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.sourceLanguageCode,
    required this.targetLanguageCode,
    required this.sourceText,
    required this.translatedText,
    required this.createdAt,
    required this.isFavorite,
  });

  /// Null until the row has been written.
  final int? id;

  final String sourceLanguageCode;
  final String targetLanguageCode;
  final String sourceText;
  final String translatedText;
  final DateTime createdAt;
  final bool isFavorite;

  Language get sourceLanguage => LanguageCatalog.resolve(
    sourceLanguageCode,
    LanguageCatalog.defaultSource,
  );

  Language get targetLanguage => LanguageCatalog.resolve(
    targetLanguageCode,
    LanguageCatalog.defaultTarget,
  );

  HistoryEntry copyWith({int? id, bool? isFavorite}) {
    return HistoryEntry(
      id: id ?? this.id,
      sourceLanguageCode: sourceLanguageCode,
      targetLanguageCode: targetLanguageCode,
      sourceText: sourceText,
      translatedText: translatedText,
      createdAt: createdAt,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, Object?> toRow() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'source_language': sourceLanguageCode,
      'target_language': targetLanguageCode,
      'source_text': sourceText,
      'translated_text': translatedText,
      'created_at': createdAt.millisecondsSinceEpoch,
      'is_favorite': isFavorite ? 1 : 0,
    };
  }

  factory HistoryEntry.fromRow(Map<String, Object?> row) {
    return HistoryEntry(
      id: row['id'] as int?,
      sourceLanguageCode: row['source_language']! as String,
      targetLanguageCode: row['target_language']! as String,
      sourceText: row['source_text']! as String,
      translatedText: row['translated_text']! as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at']! as int,
      ),
      isFavorite: (row['is_favorite'] as int? ?? 0) == 1,
    );
  }
}

/// How history is grouped in the list: Today, Yesterday, then Earlier.
enum HistorySection { today, yesterday, earlier }

extension HistorySectionX on HistorySection {
  String get label {
    switch (this) {
      case HistorySection.today:
        return 'Today';
      case HistorySection.yesterday:
        return 'Yesterday';
      case HistorySection.earlier:
        return 'Earlier';
    }
  }

  /// Which section a timestamp belongs to, relative to [now].
  static HistorySection of(DateTime timestamp, {DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();
    final DateTime startOfToday = DateTime(
      reference.year,
      reference.month,
      reference.day,
    );
    if (!timestamp.isBefore(startOfToday)) return HistorySection.today;
    if (!timestamp.isBefore(
      startOfToday.subtract(const Duration(days: 1)),
    )) {
      return HistorySection.yesterday;
    }
    return HistorySection.earlier;
  }
}

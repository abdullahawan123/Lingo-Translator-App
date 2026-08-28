import 'package:sqflite/sqflite.dart';

import '../../../core/errors/app_failure.dart';
import '../../../services/storage/app_database.dart';
import '../domain/history_entry.dart';
import '../domain/history_repository.dart';

/// SQLite-backed history.
class SqfliteHistoryRepository implements HistoryRepository {
  SqfliteHistoryRepository(this._db);

  final AppDatabase _db;

  static const String _table = AppDatabase.historyTable;

  @override
  Future<HistoryEntry> add(HistoryEntry entry) async {
    return _guard('save that translation', () async {
      final Database db = await _db.database;

      // Collapse repeats: the same text between the same languages should
      // resurface rather than stack up.
      final List<Map<String, Object?>> existing = await db.query(
        _table,
        where:
            'source_text = ? AND source_language = ? AND target_language = ?',
        whereArgs: <Object?>[
          entry.sourceText,
          entry.sourceLanguageCode,
          entry.targetLanguageCode,
        ],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        final HistoryEntry previous = HistoryEntry.fromRow(existing.first);
        final HistoryEntry refreshed = HistoryEntry(
          id: previous.id,
          sourceLanguageCode: entry.sourceLanguageCode,
          targetLanguageCode: entry.targetLanguageCode,
          sourceText: entry.sourceText,
          translatedText: entry.translatedText,
          createdAt: entry.createdAt,
          // Never silently drop a favourite the user already set.
          isFavorite: previous.isFavorite || entry.isFavorite,
        );
        await db.update(
          _table,
          refreshed.toRow(),
          where: 'id = ?',
          whereArgs: <Object?>[previous.id],
        );
        return refreshed;
      }

      final int id = await db.insert(_table, entry.toRow());
      return entry.copyWith(id: id);
    });
  }

  @override
  Future<List<HistoryEntry>> page({
    required int limit,
    required int offset,
  }) async {
    return _guard('open your history', () async {
      final Database db = await _db.database;
      final List<Map<String, Object?>> rows = await db.query(
        _table,
        orderBy: 'created_at DESC',
        limit: limit,
        offset: offset,
      );
      return rows.map(HistoryEntry.fromRow).toList(growable: false);
    });
  }

  @override
  Future<List<HistoryEntry>> favorites() async {
    return _guard('open your saved translations', () async {
      final Database db = await _db.database;
      final List<Map<String, Object?>> rows = await db.query(
        _table,
        where: 'is_favorite = 1',
        orderBy: 'created_at DESC',
      );
      return rows.map(HistoryEntry.fromRow).toList(growable: false);
    });
  }

  @override
  Future<void> setFavorite(int id, bool isFavorite) async {
    return _guard('update that translation', () async {
      final Database db = await _db.database;
      await db.update(
        _table,
        <String, Object?>{'is_favorite': isFavorite ? 1 : 0},
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    });
  }

  @override
  Future<void> delete(int id) async {
    return _guard('delete that translation', () async {
      final Database db = await _db.database;
      await db.delete(_table, where: 'id = ?', whereArgs: <Object?>[id]);
    });
  }

  @override
  Future<void> clear() async {
    return _guard('clear your history', () async {
      final Database db = await _db.database;
      await db.delete(_table);
    });
  }

  @override
  Future<int> count() async {
    return _guard('read your history', () async {
      final Database db = await _db.database;
      final List<Map<String, Object?>> result = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM $_table',
      );
      return (result.first['total'] as int?) ?? 0;
    });
  }

  /// Wraps a database call so callers only ever see an [AppFailure] describing
  /// what failed in plain words.
  Future<T> _guard<T>(String action, Future<T> Function() body) async {
    try {
      return await body();
    } catch (error) {
      if (error is AppFailure) rethrow;
      throw AppFailure(
        kind: AppFailureKind.storage,
        message: "I couldn't $action. Please try again.",
        cause: error,
      );
    }
  }
}

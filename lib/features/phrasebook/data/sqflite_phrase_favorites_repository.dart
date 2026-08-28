import 'package:sqflite/sqflite.dart';

import '../../../core/errors/app_failure.dart';
import '../../../services/storage/app_database.dart';
import '../domain/phrase_repository.dart';

/// SQLite-backed phrase favourites.
class SqflitePhraseFavoritesRepository implements PhraseFavoritesRepository {
  SqflitePhraseFavoritesRepository(this._db);

  final AppDatabase _db;

  static const String _table = AppDatabase.favoritePhraseTable;

  @override
  Future<Set<String>> favoriteIds() async {
    return _guard('open your saved phrases', () async {
      final Database db = await _db.database;
      final List<Map<String, Object?>> rows = await db.query(
        _table,
        columns: <String>['phrase_id'],
        orderBy: 'saved_at DESC',
      );
      return rows
          .map((Map<String, Object?> row) => row['phrase_id']! as String)
          .toSet();
    });
  }

  @override
  Future<void> setFavorite(String phraseId, bool isFavorite) async {
    return _guard('save that phrase', () async {
      final Database db = await _db.database;
      if (isFavorite) {
        await db.insert(_table, <String, Object?>{
          'phrase_id': phraseId,
          'saved_at': DateTime.now().millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      } else {
        await db.delete(
          _table,
          where: 'phrase_id = ?',
          whereArgs: <Object?>[phraseId],
        );
      }
    });
  }

  @override
  Future<void> clear() async {
    return _guard('clear your saved phrases', () async {
      final Database db = await _db.database;
      await db.delete(_table);
    });
  }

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

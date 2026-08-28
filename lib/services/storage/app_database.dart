import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/errors/app_failure.dart';

/// Owns the app's single SQLite database.
///
/// Everything stored here stays on the device — there is no account and no
/// server, so this file is the entirety of the app's data storage.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const String _fileName = 'lingo.db';
  static const int _version = 1;

  static const String historyTable = 'translation_history';
  static const String favoritePhraseTable = 'favorite_phrases';

  Database? _database;
  Future<Database>? _opening;

  /// Opens the database, reusing the in-flight future if two callers race.
  Future<Database> get database {
    final Database? existing = _database;
    if (existing != null) return Future<Database>.value(existing);
    return _opening ??= _open();
  }

  Future<Database> _open() async {
    try {
      final String directory = await getDatabasesPath();
      final Database db = await openDatabase(
        p.join(directory, _fileName),
        version: _version,
        onCreate: _onCreate,
        onConfigure: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
      );
      _database = db;
      return db;
    } catch (error) {
      _opening = null;
      throw AppFailure(
        kind: AppFailureKind.storage,
        message: "Your saved translations couldn't be opened. "
            'Restarting the app usually fixes this.',
        cause: error,
      );
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $historyTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        source_language TEXT NOT NULL,
        target_language TEXT NOT NULL,
        source_text TEXT NOT NULL,
        translated_text TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // History is always read newest-first, and favourites are filtered on.
    await db.execute(
      'CREATE INDEX idx_history_created_at ON $historyTable (created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_history_favorite ON $historyTable (is_favorite)',
    );

    await db.execute('''
      CREATE TABLE $favoritePhraseTable (
        phrase_id TEXT PRIMARY KEY,
        saved_at INTEGER NOT NULL
      )
    ''');
  }

  /// Closes the database. Used by tests and on sign-out-style resets.
  Future<void> close() async {
    await _database?.close();
    _database = null;
    _opening = null;
  }
}

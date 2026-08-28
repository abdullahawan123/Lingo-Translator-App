import 'history_entry.dart';

/// Reads and writes the on-device translation history.
abstract class HistoryRepository {
  /// Saves a translation and returns it with its assigned id.
  ///
  /// Repeating the same translation moves the existing row to the top instead
  /// of filling the list with duplicates.
  Future<HistoryEntry> add(HistoryEntry entry);

  /// Newest first, paged.
  Future<List<HistoryEntry>> page({required int limit, required int offset});

  /// Every favourited translation, newest first.
  Future<List<HistoryEntry>> favorites();

  Future<void> setFavorite(int id, bool isFavorite);

  Future<void> delete(int id);

  /// Removes every entry. The caller is responsible for confirming first.
  Future<void> clear();

  Future<int> count();
}

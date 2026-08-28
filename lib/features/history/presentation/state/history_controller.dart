import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/service_providers.dart';
import '../../domain/history_entry.dart';
import '../../domain/history_repository.dart';

/// The history list, loaded a page at a time.
///
/// Paging keeps the first frame fast for users with thousands of saved
/// translations; the list requests more as it approaches the bottom.
class HistoryListController extends AsyncNotifier<List<HistoryEntry>> {
  bool _hasMore = true;
  bool _isLoadingMore = false;

  bool get hasMore => _hasMore;

  HistoryRepository get _repository => ref.read(historyRepositoryProvider);

  @override
  Future<List<HistoryEntry>> build() async {
    _hasMore = true;
    final List<HistoryEntry> first = await _repository.page(
      limit: AppConstants.historyPageSize,
      offset: 0,
    );
    _hasMore = first.length == AppConstants.historyPageSize;
    return first;
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    final List<HistoryEntry>? current = state.valueOrNull;
    if (current == null) return;

    _isLoadingMore = true;
    try {
      final List<HistoryEntry> next = await _repository.page(
        limit: AppConstants.historyPageSize,
        offset: current.length,
      );
      _hasMore = next.length == AppConstants.historyPageSize;
      state = AsyncValue<List<HistoryEntry>>.data(
        <HistoryEntry>[...current, ...next],
      );
    } catch (error, stackTrace) {
      state = AsyncValue<List<HistoryEntry>>.error(error, stackTrace);
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<void> toggleFavorite(HistoryEntry entry) async {
    final int? id = entry.id;
    if (id == null) return;

    final bool next = !entry.isFavorite;
    // Update on screen first; the write is fast and reverting on failure would
    // be more jarring than the rare inconsistency.
    _replace(entry.copyWith(isFavorite: next));
    await _repository.setFavorite(id, next);
    ref.invalidate(favoriteTranslationsProvider);
  }

  Future<void> delete(HistoryEntry entry) async {
    final int? id = entry.id;
    if (id == null) return;

    final List<HistoryEntry>? current = state.valueOrNull;
    if (current != null) {
      state = AsyncValue<List<HistoryEntry>>.data(
        current.where((HistoryEntry e) => e.id != id).toList(growable: false),
      );
    }
    await _repository.delete(id);
    ref.invalidate(favoriteTranslationsProvider);
  }

  Future<void> clearAll() async {
    state = const AsyncValue<List<HistoryEntry>>.data(<HistoryEntry>[]);
    _hasMore = false;
    await _repository.clear();
    ref.invalidate(favoriteTranslationsProvider);
  }

  void _replace(HistoryEntry updated) {
    final List<HistoryEntry>? current = state.valueOrNull;
    if (current == null) return;
    state = AsyncValue<List<HistoryEntry>>.data(<HistoryEntry>[
      for (final HistoryEntry entry in current)
        if (entry.id == updated.id) updated else entry,
    ]);
  }
}

final AsyncNotifierProvider<HistoryListController, List<HistoryEntry>>
historyListProvider =
    AsyncNotifierProvider<HistoryListController, List<HistoryEntry>>(
      HistoryListController.new,
    );

/// Favourited translations, shown on their own tab in History.
final FutureProvider<List<HistoryEntry>> favoriteTranslationsProvider =
    FutureProvider<List<HistoryEntry>>((Ref ref) async {
      return ref.watch(historyRepositoryProvider).favorites();
    });

/// The few most recent translations shown on the home screen.
final Provider<List<HistoryEntry>> recentTranslationsProvider =
    Provider<List<HistoryEntry>>((Ref ref) {
      final List<HistoryEntry> all =
          ref.watch(historyListProvider).valueOrNull ?? const <HistoryEntry>[];
      return all.take(3).toList(growable: false);
    });

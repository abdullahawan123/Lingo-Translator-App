import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../routing/app_router.dart';
import '../../../translation/presentation/state/language_controller.dart';
import '../../../translation/presentation/state/translation_controller.dart';
import '../../domain/history_entry.dart';
import '../state/history_controller.dart';
import '../widgets/history_entry_tile.dart';

/// Everything the user has translated, plus the ones they starred.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 2,
    vsync: this,
  );
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  /// Loads the next page shortly before the user reaches the bottom.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final double remaining =
        _scrollController.position.maxScrollExtent -
        _scrollController.position.pixels;
    if (remaining < 400) {
      ref.read(historyListProvider.notifier).loadMore();
    }
  }

  Future<void> _reopen(HistoryEntry entry) async {
    // Both notifiers are resolved before the first await: they belong to the
    // container and stay usable even if this screen goes away mid-flight,
    // whereas `ref` would not.
    final LanguageController languages = ref.read(languageProvider.notifier);
    final TranslationController translation = ref.read(
      translationProvider.notifier,
    );
    final GoRouter router = GoRouter.of(context);

    await languages.setSource(entry.sourceLanguage);
    await languages.setTarget(entry.targetLanguage);
    await translation.translateText(entry.sourceText);
    if (!mounted) return;
    router.go(AppRoutes.home);
  }

  Future<void> _confirmClearAll() async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Delete all history?',
      message:
          'This removes every translation saved on this device, including the '
          'ones you starred. It cannot be undone.',
      confirmLabel: 'Delete all',
    );
    if (!confirmed || !mounted) return;

    await ref.read(historyListProvider.notifier).clearAll();
    if (!mounted) return;
    AppFeedback.showMessage(context, 'History deleted');
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<HistoryEntry>> history = ref.watch(
      historyListProvider,
    );
    final bool hasAny = (history.valueOrNull ?? const <HistoryEntry>[])
        .isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: <Widget>[
          if (hasAny)
            IconButton(
              onPressed: _confirmClearAll,
              tooltip: 'Delete all history',
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const <Widget>[
            Tab(text: 'All'),
            Tab(text: 'Saved'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: <Widget>[_buildAllTab(history), _buildSavedTab()],
      ),
    );
  }

  Widget _buildAllTab(AsyncValue<List<HistoryEntry>> history) {
    return history.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace _) => _ErrorView(
        message: ErrorMapper.map(error).message,
        onRetry: () => ref.invalidate(historyListProvider),
      ),
      data: (List<HistoryEntry> entries) {
        if (entries.isEmpty) {
          return EmptyState(
            icon: Icons.history_rounded,
            title: 'Nothing here yet',
            message:
                'Translations you make are saved here so you can find them '
                'again later. Everything stays on this device.',
            actionLabel: 'Translate something',
            onAction: () => context.go(AppRoutes.home),
          );
        }

        final List<Widget> children = <Widget>[];
        HistorySection? currentSection;

        for (final HistoryEntry entry in entries) {
          final HistorySection section = HistorySectionX.of(entry.createdAt);
          if (section != currentSection) {
            currentSection = section;
            children.add(
              Padding(
                padding: EdgeInsets.only(
                  top: children.isEmpty ? 0 : AppSpacing.xl,
                  bottom: AppSpacing.sm,
                ),
                child: Text(
                  section.label,
                  style: context.texts.titleSmall?.copyWith(
                    color: context.palette.textSecondary,
                  ),
                ),
              ),
            );
          }
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: HistoryEntryTile(
                entry: entry,
                onTap: () => _reopen(entry),
                onToggleFavorite: () => ref
                    .read(historyListProvider.notifier)
                    .toggleFavorite(entry),
                onDelete: () => _delete(entry),
              ),
            ),
          );
        }

        if (ref.read(historyListProvider.notifier).hasMore) {
          children.add(
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        return ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.lg,
            AppSpacing.screenPadding,
            AppSpacing.xxxl,
          ),
          children: children,
        );
      },
    );
  }

  Future<void> _delete(HistoryEntry entry) async {
    await ref.read(historyListProvider.notifier).delete(entry);
    if (!mounted) return;
    AppFeedback.showMessage(context, 'Translation deleted');
  }

  Widget _buildSavedTab() {
    final AsyncValue<List<HistoryEntry>> favorites = ref.watch(
      favoriteTranslationsProvider,
    );

    return favorites.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace _) => _ErrorView(
        message: ErrorMapper.map(error).message,
        onRetry: () => ref.invalidate(favoriteTranslationsProvider),
      ),
      data: (List<HistoryEntry> entries) {
        if (entries.isEmpty) {
          return const EmptyState(
            icon: Icons.star_border_rounded,
            title: 'No saved translations',
            message:
                'Tap the star on any translation to keep it here, ready for '
                'when you need it again.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.lg,
            AppSpacing.screenPadding,
            AppSpacing.xxxl,
          ),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (BuildContext context, int index) {
            final HistoryEntry entry = entries[index];
            return HistoryEntryTile(
              entry: entry,
              onTap: () => _reopen(entry),
              onToggleFavorite: () =>
                  ref.read(historyListProvider.notifier).toggleFavorite(entry),
              onDelete: () => _delete(entry),
            );
          },
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.error_outline_rounded,
      title: 'Something went wrong',
      message: message,
      actionLabel: 'Try again',
      onAction: onRetry,
    );
  }
}

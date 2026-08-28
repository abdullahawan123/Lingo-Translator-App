import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/providers/service_providers.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/translation/language_catalog.dart';
import '../../../translation/presentation/state/translation_controller.dart';

/// Download languages for offline use, and remove ones no longer needed.
///
/// Users see "language packs", never "models": the point is that a language
/// works without a connection, not how it is implemented.
class LanguagePacksScreen extends ConsumerStatefulWidget {
  const LanguagePacksScreen({super.key});

  @override
  ConsumerState<LanguagePacksScreen> createState() =>
      _LanguagePacksScreenState();
}

class _LanguagePacksScreenState extends ConsumerState<LanguagePacksScreen> {
  final TextEditingController _searchController = TextEditingController();

  /// Codes with a download or delete in flight.
  final Set<String> _busy = <String>{};

  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// The container outlives this screen, so it is the safe way to refresh
  /// providers once a download that the user may have walked away from
  /// finishes. Touching `ref` after the await would throw instead.
  ProviderContainer get _container =>
      ProviderScope.containerOf(context, listen: false);

  Future<void> _download(Language language) async {
    final ProviderContainer container = _container;
    setState(() => _busy.add(language.code));
    try {
      await container.read(languagePackServiceProvider).download(language.code);
      // Asking for it back cancels the "don't put this one back" note that
      // deleting it left behind.
      await container
          .read(preferencesServiceProvider)
          .forgetRemovedPack(language.code);
      container.invalidate(languagePackStatusProvider);
      if (!mounted) return;
      AppFeedback.showMessage(
        context,
        '${language.name} is ready to use offline',
      );
    } catch (error) {
      if (!mounted) return;
      AppFeedback.showFailure(context, ErrorMapper.map(error));
    } finally {
      if (mounted) setState(() => _busy.remove(language.code));
    }
  }

  Future<void> _delete(Language language) async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Remove ${language.name}?',
      message:
          '${language.name} will need to be downloaded again before it works '
          'offline.',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !mounted) return;

    final ProviderContainer container = _container;
    setState(() => _busy.add(language.code));
    try {
      await container.read(languagePackServiceProvider).delete(language.code);
      // Remembered so the automatic downloads don't quietly put it back on the
      // next launch, which would make this button look broken.
      await container
          .read(preferencesServiceProvider)
          .rememberRemovedPack(language.code);
      container.invalidate(languagePackStatusProvider);
      if (!mounted) return;
      AppFeedback.showMessage(context, '${language.name} removed');
    } catch (error) {
      if (!mounted) return;
      AppFeedback.showFailure(context, ErrorMapper.map(error));
    } finally {
      if (mounted) setState(() => _busy.remove(language.code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<Set<String>> packs = ref.watch(languagePackStatusProvider);
    final bool isOnline = ref.watch(connectivityProvider).valueOrNull ?? true;
    final List<Language> languages = LanguageCatalog.search(_query);

    return Scaffold(
      appBar: AppBar(title: const Text('Language packs')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.sm,
              AppSpacing.screenPadding,
              AppSpacing.md,
            ),
            child: Column(
              children: <Widget>[
                Text(
                  'Downloaded languages work with no internet connection. '
                  'You can remove them at any time to free up space.',
                  style: context.texts.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _searchController,
                  onChanged: (String value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    hintText: 'Search languages',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                if (!isOnline) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  const _OfflineNotice(),
                ],
              ],
            ),
          ),
          Expanded(
            child: packs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object error, StackTrace _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxxl),
                  child: Text(
                    ErrorMapper.map(error).message,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (Set<String> downloaded) {
                if (languages.isEmpty) {
                  return Center(
                    child: Text(
                      'No languages match “${_query.trim()}”.',
                      style: context.texts.bodyMedium,
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
                  itemCount: languages.length,
                  itemBuilder: (BuildContext context, int index) {
                    final Language language = languages[index];
                    return _PackTile(
                      language: language,
                      isDownloaded: downloaded.contains(language.code),
                      isBusy: _busy.contains(language.code),
                      canDownload: isOnline,
                      onDownload: () => _download(language),
                      onDelete: () => _delete(language),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.cloud_off_rounded,
            size: 18,
            color: context.palette.textSecondary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Downloading a language pack needs an internet connection.',
              style: context.texts.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _PackTile extends StatelessWidget {
  const _PackTile({
    required this.language,
    required this.isDownloaded,
    required this.isBusy,
    required this.canDownload,
    required this.onDownload,
    required this.onDelete,
  });

  final Language language;
  final bool isDownloaded;
  final bool isBusy;
  final bool canDownload;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final Widget trailing;
    if (isBusy) {
      trailing = const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2.5),
      );
    } else if (isDownloaded) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.check_circle_rounded,
            color: context.palette.success,
            size: 22,
          ),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Remove ${language.name}',
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      );
    } else {
      trailing = IconButton(
        onPressed: canDownload ? onDownload : null,
        tooltip: 'Download ${language.name}',
        icon: const Icon(Icons.download_rounded),
      );
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenPadding,
      ),
      title: Text(language.name),
      subtitle: Text(
        isBusy
            ? 'Working…'
            : isDownloaded
            ? 'Ready to use offline'
            : 'Not downloaded',
        style: TextStyle(
          color: isDownloaded && !isBusy
              ? context.palette.success
              : context.palette.textSecondary,
        ),
      ),
      trailing: trailing,
    );
  }
}

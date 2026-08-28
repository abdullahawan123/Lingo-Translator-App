import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/service_providers.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../routing/app_router.dart';
import '../../../history/domain/history_entry.dart';
import '../../../history/presentation/state/history_controller.dart';
import '../../../history/presentation/widgets/history_entry_tile.dart';
import '../../../phrasebook/presentation/widgets/situations_strip.dart';
import '../../../travel/presentation/widgets/local_pack_card.dart';
import '../state/language_controller.dart';
import '../state/translation_controller.dart';
import '../widgets/failure_banner.dart';
import '../widgets/language_selector_bar.dart';
import '../widgets/quick_actions_row.dart';
import '../widgets/translation_input_card.dart';
import '../widgets/translation_result_card.dart';

/// The main screen. Everything needed to translate something is above the
/// fold; the rest of the screen is there once that is done.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _reopen(
    BuildContext context,
    WidgetRef ref,
    HistoryEntry entry,
  ) async {
    // Reopening restores the languages the entry was translated with, so the
    // result the user sees matches the one they tapped.
    await ref.read(languageProvider.notifier).setSource(entry.sourceLanguage);
    await ref.read(languageProvider.notifier).setTarget(entry.targetLanguage);
    await ref.read(translationProvider.notifier).translateText(entry.sourceText);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TranslationState state = ref.watch(translationProvider);
    final List<HistoryEntry> recents = ref.watch(recentTranslationsProvider);
    final bool isOnline =
        ref.watch(connectivityProvider).valueOrNull ?? true;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.lg,
            AppSpacing.screenPadding,
            AppSpacing.xxxl,
          ),
          children: <Widget>[
            _Header(isOnline: isOnline),
            const SizedBox(height: AppSpacing.xl),

            // Sits above the language bar because it can change what the user
            // picks there, and hides itself when it has nothing to say.
            const LocalPackCard(),

            const LanguageSelectorBar(),
            const SizedBox(height: AppSpacing.md),

            const TranslationInputCard(),

            if (state.failure != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              FailureBanner(
                failure: state.failure!,
                isBusy: state.isDownloadingPack,
                onDismiss: ref.read(translationProvider.notifier).dismissFailure,
                onAction: state.canDownloadPack
                    ? ref
                          .read(translationProvider.notifier)
                          .downloadMissingPacksAndRetry
                    : null,
              ),
            ],

            if (state.hasResult) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              TranslationResultCard(
                translatedText: state.result!.translatedText,
                targetLanguage: state.result!.targetLanguage,
                detectedLanguage: state.result!.wasLanguageDetected
                    ? state.result!.sourceLanguage
                    : null,
                isStale: state.isTranslating,
              ),
            ],

            const SizedBox(height: AppSpacing.xxl),
            const QuickActionsRow(),

            const SizedBox(height: AppSpacing.xxl),
            SectionHeader(
              title: 'Situations',
              subtitle: 'Phrases that already work, for where you are',
              actionLabel: 'See all',
              onAction: () => context.go(AppRoutes.phrasebook),
            ),
            const SituationsStrip(),

            if (recents.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xxl),
              SectionHeader(
                title: 'Recent',
                actionLabel: 'See all',
                onAction: () => context.go(AppRoutes.history),
              ),
              for (final HistoryEntry entry in recents) ...<Widget>[
                HistoryEntryTile(
                  entry: entry,
                  showActions: false,
                  onTap: () => _reopen(context, ref, entry),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.isOnline});

  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Translate', style: context.texts.displaySmall),
              const SizedBox(height: 2),
              Text(
                AppConstants.appTagline,
                style: context.texts.bodyMedium?.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (!isOnline) const _OfflineBadge(),
      ],
    );
  }
}

/// A calm indicator rather than an error.
///
/// Translation keeps working offline once packs are downloaded, so this says
/// what is true without suggesting something is broken.
class _OfflineBadge extends StatelessWidget {
  const _OfflineBadge();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Offline mode. Downloaded languages still work.',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: context.palette.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.cloud_off_rounded,
              size: 16,
              color: context.palette.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text('Offline', style: context.texts.bodySmall),
          ],
        ),
      ),
    );
  }
}

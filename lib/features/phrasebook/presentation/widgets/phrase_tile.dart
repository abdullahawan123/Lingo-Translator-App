import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/phrase.dart';
import '../state/phrasebook_controller.dart';
import 'phrase_translation_sheet.dart';

/// One phrase in a list, with a star to save it.
class PhraseTile extends ConsumerWidget {
  const PhraseTile({super.key, required this.phrase, this.emphasise = false});

  final Phrase phrase;

  /// Larger text for the emergency category, which is read under pressure and
  /// often shown to a stranger at arm's length.
  final bool emphasise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Set<String> favorites =
        ref.watch(phraseFavoritesProvider).valueOrNull ?? const <String>{};
    final bool isSaved = favorites.contains(phrase.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: context.colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: () => showPhraseSheet(context, phrase),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: context.colors.outlineVariant),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    phrase.text,
                    style: emphasise
                        ? context.texts.titleMedium?.copyWith(fontSize: 20)
                        : context.texts.bodyLarge,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton(
                  onPressed: () {
                    unawaited(
                      ref
                          .read(phraseFavoritesProvider.notifier)
                          .toggle(phrase.id),
                    );
                    unawaited(HapticFeedback.selectionClick());
                  },
                  tooltip: isSaved
                      ? 'Remove ${phrase.text} from saved'
                      : 'Save ${phrase.text}',
                  icon: Icon(
                    isSaved ? Icons.star_rounded : Icons.star_border_rounded,
                    color: isSaved ? context.palette.warning : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

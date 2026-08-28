import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/translation/language_catalog.dart';
import '../state/language_controller.dart';
import 'language_picker_sheet.dart';

/// The "From ⇄ To" control.
///
/// Deliberately the most prominent thing under the title: choosing the two
/// languages is the first thing a user does.
class LanguageSelectorBar extends ConsumerWidget {
  const LanguageSelectorBar({super.key, this.allowAutoDetect = true});

  /// Conversation and camera modes need a definite source language, so they
  /// turn auto-detect off.
  final bool allowAutoDetect;

  Future<void> _pickSource(BuildContext context, WidgetRef ref) async {
    // The notifier is read before the picker opens. This bar is rebuilt or
    // removed by several screens, and `ref` is unusable once that happens —
    // the notifier itself lives in the container and is not.
    final LanguageController languages = ref.read(languageProvider.notifier);
    final Language? chosen = await showLanguagePicker(
      context,
      selected: ref.read(languageProvider).source,
      allowAutoDetect: allowAutoDetect,
      title: 'Translate from',
    );
    if (chosen != null) {
      await languages.setSource(chosen);
    }
  }

  Future<void> _pickTarget(BuildContext context, WidgetRef ref) async {
    final LanguageController languages = ref.read(languageProvider.notifier);
    final Language? chosen = await showLanguagePicker(
      context,
      selected: ref.read(languageProvider).target,
      allowAutoDetect: false,
      title: 'Translate to',
    );
    if (chosen != null) {
      await languages.setTarget(chosen);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LanguagePair pair = ref.watch(languageProvider);

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _LanguageButton(
              label: 'From',
              language: pair.source,
              onTap: () => _pickSource(context, ref),
            ),
          ),
          _SwapButton(
            onTap: () {
              // The swap happens first and the haptic is fired and forgotten:
              // a device that is slow to buzz must never delay the action.
              unawaited(ref.read(languageProvider.notifier).swap());
              unawaited(HapticFeedback.selectionClick());
            },
          ),
          Expanded(
            child: _LanguageButton(
              label: 'To',
              language: pair.target,
              onTap: () => _pickTarget(context, ref),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({
    required this.label,
    required this.language,
    required this.onTap,
  });

  final String label;
  final Language language;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isAuto = LanguageCatalog.isAutoDetect(language);
    final String display = isAuto ? 'Detect' : language.name;

    return Semantics(
      button: true,
      label: '$label: $display. Tap to change.',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: context.texts.bodySmall?.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: <Widget>[
                  if (isAuto) ...<Widget>[
                    Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      display,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.expand_more,
                    size: 20,
                    color: context.palette.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SwapButton extends StatelessWidget {
  const _SwapButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Swap languages',
      child: IconButton.filledTonal(
        onPressed: onTap,
        icon: const Icon(Icons.swap_horiz),
        iconSize: 22,
        style: IconButton.styleFrom(
          backgroundColor: context.palette.surfaceMuted,
          foregroundColor: context.colors.primary,
          minimumSize: const Size(
            AppSizes.minTapTarget,
            AppSizes.minTapTarget,
          ),
        ),
      ),
    );
  }
}

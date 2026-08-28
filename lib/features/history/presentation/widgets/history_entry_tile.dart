import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../translation/presentation/widgets/speak_button.dart';
import '../../domain/history_entry.dart';

/// One saved translation in a list.
class HistoryEntryTile extends StatelessWidget {
  const HistoryEntryTile({
    super.key,
    required this.entry,
    required this.onTap,
    this.onToggleFavorite,
    this.onDelete,
    this.showActions = true,
  });

  final HistoryEntry entry;

  /// Reopens the entry on the translate screen.
  final VoidCallback onTap;

  final VoidCallback? onToggleFavorite;
  final VoidCallback? onDelete;

  /// Home shows a compact version without the row of buttons.
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final Widget tile = Material(
      color: context.colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: context.colors.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    '${entry.sourceLanguage.name} → ${entry.targetLanguage.name}',
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (entry.isFavorite && !showActions)
                    Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: context.palette.warning,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                entry.sourceText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: entry.sourceLanguage.textDirection,
                style: context.texts.bodyMedium?.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                entry.translatedText,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textDirection: entry.targetLanguage.textDirection,
                style: context.texts.titleSmall?.copyWith(fontSize: 17),
              ),
              if (showActions) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: <Widget>[
                    SpeakButton(
                      text: entry.translatedText,
                      language: entry.targetLanguage,
                      compact: true,
                    ),
                    if (onToggleFavorite != null)
                      IconButton(
                        onPressed: onToggleFavorite,
                        tooltip: entry.isFavorite
                            ? 'Remove from saved'
                            : 'Save this translation',
                        icon: Icon(
                          entry.isFavorite
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: entry.isFavorite
                              ? context.palette.warning
                              : null,
                        ),
                      ),
                    const Spacer(),
                    if (onDelete != null)
                      IconButton(
                        onPressed: onDelete,
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Semantics(
      label:
          '${entry.sourceLanguage.name} to ${entry.targetLanguage.name}. '
          '${entry.sourceText}. Translated: ${entry.translatedText}',
      child: tile,
    );
  }
}

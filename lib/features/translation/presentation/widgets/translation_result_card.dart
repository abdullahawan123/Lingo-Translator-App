import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../services/translation/language.dart';
import 'speak_button.dart';

/// Shows a finished translation with the three things a user wants next:
/// hear it, copy it, or show it to someone else.
class TranslationResultCard extends StatelessWidget {
  const TranslationResultCard({
    super.key,
    required this.translatedText,
    required this.targetLanguage,
    this.detectedLanguage,
    this.isStale = false,
  });

  final String translatedText;
  final Language targetLanguage;

  /// Set when the source language was detected rather than chosen, so the user
  /// can see what the app decided.
  final Language? detectedLanguage;

  /// Dims the card while a newer translation is in flight.
  final bool isStale;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: translatedText));
    await HapticFeedback.lightImpact();
    if (!context.mounted) return;
    AppFeedback.showMessage(context, 'Copied');
  }

  Future<void> _share() async {
    await SharePlus.instance.share(ShareParams(text: translatedText));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: isStale ? 0.45 : 1,
      child: AppCard(
        semanticLabel:
            'Translation in ${targetLanguage.name}: $translatedText',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  targetLanguage.name,
                  style: context.texts.bodySmall?.copyWith(
                    color: context.colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (detectedLanguage != null) ...<Widget>[
                  const Spacer(),
                  Flexible(
                    child: Text(
                      'Detected ${detectedLanguage!.name}',
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SelectableText(
              translatedText,
              textDirection: targetLanguage.textDirection,
              style: context.texts.headlineSmall?.copyWith(height: 1.3),
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: <Widget>[
                SpeakButton(
                  text: translatedText,
                  language: targetLanguage,
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _copy(context),
                  icon: const Icon(Icons.copy_rounded, size: 20),
                  label: const Text('Copy'),
                ),
                TextButton.icon(
                  onPressed: _share,
                  icon: const Icon(Icons.ios_share_rounded, size: 20),
                  label: const Text('Share'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

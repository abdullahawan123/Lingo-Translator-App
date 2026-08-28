import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../translation/presentation/widgets/speak_button.dart';
import '../../domain/conversation_turn.dart';

/// One turn in the conversation.
///
/// The translation is the larger, primary text: it is what the other person
/// actually needs to read. The original sits above it in smaller type so the
/// speaker can confirm they were heard correctly.
class ConversationBubble extends StatelessWidget {
  const ConversationBubble({super.key, required this.turn});

  final ConversationTurn turn;

  @override
  Widget build(BuildContext context) {
    final bool isYou = turn.speaker == Speaker.you;
    final Color background = isYou
        ? context.colors.primaryContainer
        : context.colors.secondaryContainer;
    final Color foreground = isYou
        ? context.colors.onPrimaryContainer
        : context.colors.onSecondaryContainer;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: isYou
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              isYou ? 'You' : 'Them',
              style: context.texts.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.85,
            ),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(AppRadius.lg),
                  topRight: const Radius.circular(AppRadius.lg),
                  bottomLeft: Radius.circular(
                    isYou ? AppRadius.lg : AppRadius.sm,
                  ),
                  bottomRight: Radius.circular(
                    isYou ? AppRadius.sm : AppRadius.lg,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    turn.spokenText,
                    textDirection: turn.spokenLanguage.textDirection,
                    style: context.texts.bodySmall?.copyWith(
                      color: foreground.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    turn.translatedText,
                    textDirection: turn.translatedLanguage.textDirection,
                    style: context.texts.titleMedium?.copyWith(
                      color: foreground,
                      fontSize: 19,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: SpeakButton(
                      text: turn.translatedText,
                      language: turn.translatedLanguage,
                      compact: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

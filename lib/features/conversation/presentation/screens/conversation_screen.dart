import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../services/translation/language.dart';
import '../../../translation/presentation/state/language_controller.dart';
import '../../../translation/presentation/widgets/failure_banner.dart';
import '../../../translation/presentation/widgets/language_selector_bar.dart';
import '../../../voice_translation/presentation/widgets/voice_input_sheet.dart';
import '../../domain/conversation_turn.dart';
import '../state/conversation_controller.dart';
import '../widgets/conversation_bubble.dart';

/// Two-way conversation: one big button per person, no setup.
class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({super.key});

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _takeTurn(Speaker speaker) async {
    final LanguagePair pair = ref.read(languageProvider);
    final Language language = speaker == Speaker.you
        ? pair.effectiveSource
        : pair.target;

    final String? spoken = await showVoiceInputSheet(
      context,
      language: language,
    );
    // The sheet can be dismissed by navigating away entirely.
    if (spoken == null || spoken.trim().isEmpty || !mounted) return;

    await ref
        .read(conversationProvider.notifier)
        .addSpokenText(speaker, spoken);
    _scrollToLatest();
  }

  void _scrollToLatest() {
    // Wait for the new bubble to be laid out before scrolling to it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _confirmClear() async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Clear this conversation?',
      message: 'The messages above will be removed.',
      confirmLabel: 'Clear',
    );
    // The screen can be popped while the dialog is up, and `ref` stops working
    // the moment it is.
    if (confirmed && mounted) {
      ref.read(conversationProvider.notifier).clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ConversationState state = ref.watch(conversationProvider);
    final LanguagePair pair = ref.watch(languageProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conversation'),
        actions: <Widget>[
          if (!state.isEmpty)
            IconButton(
              onPressed: _confirmClear,
              tooltip: 'Clear conversation',
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.sm,
                AppSpacing.screenPadding,
                AppSpacing.md,
              ),
              // Conversation needs a definite language on both sides, so
              // auto-detect is not offered here.
              child: LanguageSelectorBar(allowAutoDetect: false),
            ),

            Expanded(
              child: state.isEmpty
                  ? const EmptyState(
                      icon: Icons.forum_outlined,
                      title: 'Start talking',
                      message:
                          'Tap your button below and speak. Your words are '
                          'translated and read aloud, then hand the phone over '
                          'and let them tap theirs.',
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        0,
                        AppSpacing.screenPadding,
                        AppSpacing.lg,
                      ),
                      itemCount: state.turns.length,
                      itemBuilder: (BuildContext context, int index) {
                        return ConversationBubble(turn: state.turns[index]);
                      },
                    ),
            ),

            if (state.failure != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: FailureBanner(
                  failure: state.failure!,
                  onDismiss:
                      ref.read(conversationProvider.notifier).dismissFailure,
                ),
              ),

            if (state.isTranslating)
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.md),
                child: LinearProgressIndicator(minHeight: 2),
              ),

            _TurnControls(
              yourLanguage: pair.effectiveSource,
              theirLanguage: pair.target,
              onYourTurn: () => _takeTurn(Speaker.you),
              onTheirTurn: () => _takeTurn(Speaker.them),
            ),
          ],
        ),
      ),
    );
  }
}

/// The two big buttons. Labelled with both the role and the language so it is
/// obvious which one to hand over.
class _TurnControls extends StatelessWidget {
  const _TurnControls({
    required this.yourLanguage,
    required this.theirLanguage,
    required this.onYourTurn,
    required this.onTheirTurn,
  });

  final Language yourLanguage;
  final Language theirLanguage;
  final VoidCallback onYourTurn;
  final VoidCallback onTheirTurn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.lg,
        AppSpacing.screenPadding,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHighest,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _TurnButton(
              title: 'Your turn',
              language: yourLanguage,
              color: context.colors.primary,
              onTap: onYourTurn,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _TurnButton(
              title: 'Their turn',
              language: theirLanguage,
              color: context.colors.secondary,
              onTap: onTheirTurn,
            ),
          ),
        ],
      ),
    );
  }
}

class _TurnButton extends StatelessWidget {
  const _TurnButton({
    required this.title,
    required this.language,
    required this.color,
    required this.onTap,
  });

  final String title;
  final Language language;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. Speak in ${language.name}.',
      excludeSemantics: true,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.lg,
              horizontal: AppSpacing.md,
            ),
            child: Column(
              children: <Widget>[
                Icon(Icons.mic_rounded, size: 30, color: _onColor(context)),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  title,
                  style: context.texts.titleSmall?.copyWith(
                    color: _onColor(context),
                  ),
                ),
                Text(
                  language.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.bodySmall?.copyWith(
                    color: _onColor(context).withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _onColor(BuildContext context) {
    return color == context.colors.primary
        ? context.colors.onPrimary
        : context.colors.onSecondary;
  }
}

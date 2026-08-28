import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/script_input_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/translation/language_catalog.dart';
import '../../../../services/translation/language_script.dart';
import '../../../voice_translation/presentation/widgets/voice_input_sheet.dart';
import '../state/language_controller.dart';
import '../state/translation_controller.dart';

/// The box the user types or speaks into, plus the Translate button.
class TranslationInputCard extends ConsumerStatefulWidget {
  const TranslationInputCard({super.key});

  @override
  ConsumerState<TranslationInputCard> createState() =>
      _TranslationInputCardState();
}

class _TranslationInputCardState extends ConsumerState<TranslationInputCard> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  /// Set when the user tries to type something the chosen language is not
  /// written in. Cleared on the next accepted keystroke and after a moment, so
  /// the explanation appears when it is needed and then gets out of the way.
  bool _wasRejected = false;
  Timer? _rejectionTimer;

  @override
  void dispose() {
    _rejectionTimer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onRejected() {
    _rejectionTimer?.cancel();
    // The formatter runs during the build that applies the keystroke, so the
    // notice is scheduled rather than set straight away.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _wasRejected) return;
      setState(() => _wasRejected = true);
    });
    _rejectionTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _wasRejected = false);
    });
  }

  void _onChanged(String value) {
    if (_wasRejected) {
      _rejectionTimer?.cancel();
      setState(() => _wasRejected = false);
    }
    ref.read(translationProvider.notifier).setInput(value);
  }

  /// Mirrors state back into the field when the text was set from elsewhere —
  /// a phrase, a voice result or a reopened history entry.
  void _syncController(String input) {
    if (_controller.text == input) return;
    _controller.value = TextEditingValue(
      text: input,
      selection: TextSelection.collapsed(offset: input.length),
    );
  }

  Future<void> _startVoiceInput() async {
    final LanguagePair pair = ref.read(languageProvider);
    // Read the notifier up front: it is owned by the provider container and
    // stays valid even if this card is disposed while the sheet is open, which
    // reading `ref` after the await would not be.
    final TranslationController translation = ref.read(
      translationProvider.notifier,
    );

    // Speech needs a definite language; auto-detect falls back to the default.
    final String? spoken = await showVoiceInputSheet(
      context,
      language: pair.effectiveSource,
    );
    if (spoken == null || spoken.trim().isEmpty) return;
    await translation.translateText(spoken);
  }

  /// The language as a `Locale`, so the keyboard hint carries the region too:
  /// `ur-PK` picks a better layout than a bare `ur`.
  static Locale _localeOf(Language language) {
    final List<String> parts = language.preferredLocale.split(RegExp('[-_]'));
    return parts.length > 1
        ? Locale(parts.first, parts[1])
        : Locale(parts.first);
  }

  /// Drops anything in the box that the newly chosen language cannot be
  /// written in.
  void _reconcileInput(Language source) {
    final LanguageScript? script = LanguageCatalog.isAutoDetect(source)
        ? null
        : LanguageScripts.of(source);
    if (script == null) return;

    final String current = ref.read(translationProvider).input;
    if (current.isEmpty) return;

    final String kept = LanguageScripts.filter(current, script);
    if (kept == current) return;

    _onRejected();
    ref.read(translationProvider.notifier).setInput(kept);
  }

  Future<void> _translate() async {
    FocusScope.of(context).unfocus();
    await ref.read(translationProvider.notifier).translate();
  }

  @override
  Widget build(BuildContext context) {
    final TranslationState state = ref.watch(translationProvider);
    final LanguagePair pair = ref.watch(languageProvider);

    ref.listen<String>(
      translationProvider.select((TranslationState s) => s.input),
      (String? previous, String next) => _syncController(next),
    );

    // Switching "From" while there is already text in the box leaves text of
    // the wrong language sitting there. Reconciling it here — right when the
    // user changed the language, with the notice to explain it — is kinder
    // than letting the formatter swallow the lot on their next keystroke.
    ref.listen<Language>(
      languageProvider.select((LanguagePair p) => p.source),
      (Language? previous, Language next) => _reconcileInput(next),
    );

    final int length = state.input.characters.length;
    final bool nearLimit = length > AppConstants.maxInputCharacters * 0.8;

    // Auto-detect deliberately has no script: the user has not said what they
    // are about to type, so nothing may be refused.
    final LanguageScript? script = pair.isAutoDetect
        ? null
        : LanguageScripts.of(pair.source);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: _controller,
            focusNode: _focusNode,
            onChanged: _onChanged,
            onSubmitted: (_) => _translate(),
            minLines: 3,
            maxLines: 6,
            textInputAction: TextInputAction.newline,
            textCapitalization: TextCapitalization.sentences,
            textDirection: pair.isAutoDetect ? null : pair.source.textDirection,
            // Asks the keyboard to switch to the language being translated
            // from. Android honours it from API 24 and picks that layout if
            // the user has it installed; iOS ignores it entirely.
            hintLocales: pair.isAutoDetect
                ? null
                : <Locale>[_localeOf(pair.source)],
            style: context.texts.bodyLarge?.copyWith(fontSize: 19),
            inputFormatters: <TextInputFormatter>[
              LengthLimitingTextInputFormatter(
                AppConstants.maxInputCharacters,
              ),
              if (script != null)
                ScriptInputFormatter(script: script, onRejected: _onRejected),
            ],
            decoration: const InputDecoration(
              hintText: 'What would you like to say?',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              counterText: '',
            ),
          ),
          if (_wasRejected && !pair.isAutoDetect) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.keyboard_alt_outlined,
                  size: 16,
                  color: context.palette.warning,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'This box only takes ${pair.source.name}. Switch '
                    '"From" to type in another language.',
                    style: context.texts.bodySmall?.copyWith(
                      color: context.palette.warning,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              IconButton.filledTonal(
                onPressed: _startVoiceInput,
                icon: const Icon(Icons.mic_rounded),
                tooltip: 'Speak instead of typing',
                style: IconButton.styleFrom(
                  backgroundColor: context.palette.surfaceMuted,
                  foregroundColor: context.colors.primary,
                ),
              ),
              if (state.hasInput)
                IconButton(
                  onPressed: () {
                    _controller.clear();
                    ref.read(translationProvider.notifier).clear();
                  },
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Clear text',
                ),
              const Spacer(),
              if (length > 0)
                Text(
                  '$length/${AppConstants.maxInputCharacters}',
                  style: context.texts.bodySmall?.copyWith(
                    color: nearLimit
                        ? context.palette.warning
                        : context.palette.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
            onPressed: state.hasInput && !state.isTranslating
                ? _translate
                : null,
            child: state.isTranslating
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text('Translate'),
          ),
        ],
      ),
    );
  }
}

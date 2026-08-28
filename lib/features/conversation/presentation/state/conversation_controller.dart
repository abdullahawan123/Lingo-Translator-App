import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/providers/service_providers.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/translation/translation_service.dart';
import '../../../translation/presentation/state/language_controller.dart';
import '../../domain/conversation_turn.dart';

@immutable
class ConversationState {
  const ConversationState({
    this.turns = const <ConversationTurn>[],
    this.isTranslating = false,
    this.failure,
  });

  final List<ConversationTurn> turns;
  final bool isTranslating;
  final AppFailure? failure;

  bool get isEmpty => turns.isEmpty;

  ConversationState copyWith({
    List<ConversationTurn>? turns,
    bool? isTranslating,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return ConversationState(
      turns: turns ?? this.turns,
      isTranslating: isTranslating ?? this.isTranslating,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

/// Drives two-way conversation mode.
///
/// Each turn is translated into the other person's language and spoken aloud
/// straight away, which is the whole point of the mode: the phone does the
/// talking so neither person has to read a screen.
class ConversationController extends Notifier<ConversationState> {
  int _nextId = 0;

  @override
  ConversationState build() => const ConversationState();

  /// Translates something [speaker] just said and adds it to the transcript.
  Future<void> addSpokenText(Speaker speaker, String text) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final LanguagePair pair = ref.read(languageProvider);
    final Language from = speaker == Speaker.you
        ? pair.effectiveSource
        : pair.target;
    final Language to = speaker == Speaker.you
        ? pair.target
        : pair.effectiveSource;

    state = state.copyWith(isTranslating: true, clearFailure: true);

    try {
      final TranslationResult result = await ref
          .read(translationServiceProvider)
          .translate(text: trimmed, source: from, target: to);

      final ConversationTurn turn = ConversationTurn(
        id: _nextId++,
        speaker: speaker,
        spokenText: trimmed,
        translatedText: result.translatedText,
        spokenLanguage: from,
        translatedLanguage: to,
      );

      state = state.copyWith(
        turns: <ConversationTurn>[...state.turns, turn],
        isTranslating: false,
      );

      // Speak it for the other person. A speech failure must not lose the
      // turn that was just captured, so it is reported separately.
      try {
        await ref
            .read(ttsServiceProvider)
            .speak(result.translatedText, to);
      } catch (error) {
        state = state.copyWith(failure: ErrorMapper.map(error));
      }
    } catch (error) {
      state = state.copyWith(
        isTranslating: false,
        failure: ErrorMapper.map(error),
      );
    }
  }

  void reportFailure(AppFailure failure) {
    state = state.copyWith(failure: failure);
  }

  void dismissFailure() => state = state.copyWith(clearFailure: true);

  void clear() {
    ref.read(ttsServiceProvider).stop();
    state = const ConversationState();
  }
}

final NotifierProvider<ConversationController, ConversationState>
conversationProvider =
    NotifierProvider<ConversationController, ConversationState>(
      ConversationController.new,
    );

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/providers/service_providers.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/translation/language_catalog.dart';
import '../../../../services/translation/translation_service.dart';
import '../../../history/domain/history_entry.dart';
import '../../../history/presentation/state/history_controller.dart';
import '../../../settings/presentation/state/settings_controller.dart';
import 'language_controller.dart';

/// State of the main translation card.
@immutable
class TranslationState {
  const TranslationState({
    this.input = '',
    this.result,
    this.isTranslating = false,
    this.failure,
    this.isDownloadingPack = false,
  });

  final String input;
  final TranslationResult? result;
  final bool isTranslating;
  final AppFailure? failure;

  /// True while a missing language pack is being fetched.
  final bool isDownloadingPack;

  bool get hasInput => input.trim().isNotEmpty;

  bool get hasResult =>
      result != null && result!.translatedText.trim().isNotEmpty;

  /// True when the failure can be fixed by downloading a language pack, which
  /// turns the error into an actionable button rather than a dead end.
  bool get canDownloadPack =>
      failure?.kind == AppFailureKind.languagePackMissing;

  TranslationState copyWith({
    String? input,
    TranslationResult? result,
    bool? isTranslating,
    AppFailure? failure,
    bool? isDownloadingPack,
    bool clearResult = false,
    bool clearFailure = false,
  }) {
    return TranslationState(
      input: input ?? this.input,
      result: clearResult ? null : (result ?? this.result),
      isTranslating: isTranslating ?? this.isTranslating,
      failure: clearFailure ? null : (failure ?? this.failure),
      isDownloadingPack: isDownloadingPack ?? this.isDownloadingPack,
    );
  }
}

class TranslationController extends Notifier<TranslationState> {
  @override
  TranslationState build() {
    // Changing languages invalidates whatever is currently on screen.
    ref.listen<LanguagePair>(languageProvider, (
      LanguagePair? previous,
      LanguagePair next,
    ) {
      if (previous == null) return;
      if (previous.source.code != next.source.code ||
          previous.target.code != next.target.code) {
        state = state.copyWith(clearResult: true, clearFailure: true);
      }
    });
    return const TranslationState();
  }

  void setInput(String value) {
    // Clearing the box should clear the translation with it.
    if (value.trim().isEmpty) {
      state = state.copyWith(
        input: value,
        clearResult: true,
        clearFailure: true,
      );
      return;
    }
    state = state.copyWith(input: value, clearFailure: true);
  }

  /// Replaces the input and translates in one step, used by Situations,
  /// history re-opens and voice input.
  Future<void> translateText(String text) async {
    state = state.copyWith(input: text, clearFailure: true);
    await translate();
  }

  Future<void> translate() async {
    final String text = state.input.trim();
    if (text.isEmpty || state.isTranslating) return;

    final LanguagePair pair = ref.read(languageProvider);

    state = state.copyWith(
      isTranslating: true,
      clearFailure: true,
      clearResult: true,
    );

    try {
      final TranslationResult result = await ref
          .read(translationServiceProvider)
          .translate(text: text, source: pair.source, target: pair.target);

      state = state.copyWith(result: result, isTranslating: false);

      await _afterSuccess(result);
    } catch (error) {
      state = state.copyWith(
        isTranslating: false,
        failure: ErrorMapper.map(error),
      );
    }
  }

  Future<void> _afterSuccess(TranslationResult result) async {
    final AppSettings settings = ref.read(settingsProvider);

    if (settings.saveHistory) {
      // A history write must never take down a successful translation, so it
      // is deliberately swallowed here.
      try {
        await ref
            .read(historyRepositoryProvider)
            .add(
              HistoryEntry(
                id: null,
                sourceLanguageCode: result.sourceLanguage.code,
                targetLanguageCode: result.targetLanguage.code,
                sourceText: result.sourceText,
                translatedText: result.translatedText,
                createdAt: DateTime.now(),
                isFavorite: false,
              ),
            );
        ref.invalidate(historyListProvider);
      } catch (_) {
        // History is a convenience; the translation itself already succeeded.
      }
    }

    // Counts towards interstitial eligibility. The ad itself is shown later, at
    // a natural break in the flow, never on top of this result.
    ref.read(adServiceProvider).recordTranslation();

    if (settings.autoSpeak) {
      await speakResult();
    }
  }

  /// Speaks the current translation, reporting failures through state.
  Future<void> speakResult() async {
    final TranslationResult? result = state.result;
    if (result == null || result.translatedText.trim().isEmpty) return;
    try {
      await ref
          .read(ttsServiceProvider)
          .speak(result.translatedText, result.targetLanguage);
    } catch (error) {
      state = state.copyWith(failure: ErrorMapper.map(error));
    }
  }

  /// Downloads whichever packs the current pair is missing, then retries.
  Future<void> downloadMissingPacksAndRetry() async {
    if (state.isDownloadingPack) return;
    final LanguagePair pair = ref.read(languageProvider);

    state = state.copyWith(isDownloadingPack: true, clearFailure: true);

    try {
      final packs = ref.read(languagePackServiceProvider);
      final List<Language> needed = <Language>[
        if (!LanguageCatalog.isAutoDetect(pair.source)) pair.source,
        pair.target,
      ];
      for (final Language language in needed) {
        if (!await packs.isDownloaded(language.code)) {
          await packs.download(language.code);
        }
      }
      state = state.copyWith(isDownloadingPack: false);
      ref.invalidate(languagePackStatusProvider);
      await translate();
    } catch (error) {
      state = state.copyWith(
        isDownloadingPack: false,
        failure: ErrorMapper.map(error),
      );
    }
  }

  void clear() {
    ref.read(ttsServiceProvider).stop();
    state = const TranslationState();
  }

  void dismissFailure() {
    state = state.copyWith(clearFailure: true);
  }
}

final NotifierProvider<TranslationController, TranslationState>
translationProvider =
    NotifierProvider<TranslationController, TranslationState>(
      TranslationController.new,
    );

/// Which language packs are on the device, for Settings and the error banner.
final FutureProvider<Set<String>> languagePackStatusProvider =
    FutureProvider<Set<String>>((Ref ref) async {
      return ref.watch(languagePackServiceProvider).downloadedCodes();
    });

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/service_providers.dart';
import '../../../../services/storage/preferences_service.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/translation/language_catalog.dart';

/// The pair of languages currently selected.
///
/// Shared by every screen — home, conversation and camera all translate between
/// the same two languages, so switching in one place switches everywhere.
@immutable
class LanguagePair {
  const LanguagePair({required this.source, required this.target});

  /// May be [kAutoDetectLanguage].
  final Language source;
  final Language target;

  bool get isAutoDetect => LanguageCatalog.isAutoDetect(source);

  /// Source language to use when one must be concrete, e.g. for speech input.
  Language get effectiveSource =>
      isAutoDetect ? LanguageCatalog.defaultSource : source;

  LanguagePair copyWith({Language? source, Language? target}) {
    return LanguagePair(
      source: source ?? this.source,
      target: target ?? this.target,
    );
  }
}

class LanguageController extends Notifier<LanguagePair> {
  @override
  LanguagePair build() {
    final PreferencesService prefs = ref.watch(preferencesServiceProvider);
    return LanguagePair(
      source: LanguageCatalog.resolve(
        prefs.sourceLanguageCode,
        LanguageCatalog.defaultSource,
      ),
      target:
          LanguageCatalog.byCode(prefs.targetLanguageCode) ??
          LanguageCatalog.defaultTarget,
    );
  }

  PreferencesService get _prefs => ref.read(preferencesServiceProvider);

  Future<void> setSource(Language language) async {
    // Picking the language that is already the target swaps them rather than
    // leaving the user translating a language into itself.
    if (!LanguageCatalog.isAutoDetect(language) &&
        language.code == state.target.code) {
      await swap();
      return;
    }
    state = state.copyWith(source: language);
    await _prefs.setSourceLanguageCode(language.code);
    if (!LanguageCatalog.isAutoDetect(language)) {
      await _prefs.pushRecentLanguage(language.code);
      ref.invalidate(recentLanguagesProvider);
    }
  }

  Future<void> setTarget(Language language) async {
    if (language.code == state.source.code) {
      await swap();
      return;
    }
    state = state.copyWith(target: language);
    await _prefs.setTargetLanguageCode(language.code);
    await _prefs.pushRecentLanguage(language.code);
    ref.invalidate(recentLanguagesProvider);
  }

  /// Swaps the two languages.
  ///
  /// When the source is auto-detect there is nothing concrete to move across,
  /// so the previous target becomes the source and the detected default takes
  /// the target slot.
  Future<void> swap() async {
    final LanguagePair current = state;
    final Language newSource = current.target;
    final Language newTarget = current.isAutoDetect
        ? LanguageCatalog.defaultSource
        : current.source;

    if (newSource.code == newTarget.code) return;

    state = LanguagePair(source: newSource, target: newTarget);
    await _prefs.setSourceLanguageCode(newSource.code);
    await _prefs.setTargetLanguageCode(newTarget.code);
  }

  Future<void> setAutoDetect() => setSource(kAutoDetectLanguage);
}

final NotifierProvider<LanguageController, LanguagePair> languageProvider =
    NotifierProvider<LanguageController, LanguagePair>(LanguageController.new);

/// Recently used languages, newest first, for the top of the picker.
final Provider<List<Language>> recentLanguagesProvider = Provider<List<Language>>(
  (Ref ref) {
    final PreferencesService prefs = ref.watch(preferencesServiceProvider);
    return <Language>[
      for (final String code in prefs.recentLanguageCodes)
        if (LanguageCatalog.byCode(code) != null) LanguageCatalog.byCode(code)!,
    ];
  },
);

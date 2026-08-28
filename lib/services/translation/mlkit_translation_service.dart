import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

import '../../core/errors/app_failure.dart';
import '../../core/errors/error_mapper.dart';
import 'language.dart';
import 'language_catalog.dart';
import 'translation_service.dart';

/// On-device translation backed by Google ML Kit.
///
/// Runs entirely offline once the relevant language packs are present, which is
/// what lets V1 ship with no backend and no API cost.
class MlKitTranslationService implements TranslationService {
  MlKitTranslationService({LanguagePackService? packService})
    : _packService = packService ?? MlKitLanguagePackService();

  final LanguagePackService _packService;

  final LanguageIdentifier _identifier = LanguageIdentifier(
    confidenceThreshold: 0.5,
  );

  /// Only one translator is kept alive at a time. Each one holds a native
  /// object, so the previous is closed as soon as the language pair changes.
  OnDeviceTranslator? _translator;
  String? _translatorKey;

  @override
  Future<TranslationResult> translate({
    required String text,
    required Language source,
    required Language target,
  }) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      return TranslationResult(
        sourceText: '',
        translatedText: '',
        sourceLanguage: source,
        targetLanguage: target,
      );
    }

    bool detected = false;
    Language resolvedSource = source;

    if (LanguageCatalog.isAutoDetect(source)) {
      final Language? guess = await detectLanguage(trimmed);
      if (guess == null) {
        throw const AppFailure(
          kind: AppFailureKind.unknown,
          message: "I couldn't work out what language that is. "
              'Try picking the language yourself.',
        );
      }
      resolvedSource = guess;
      detected = true;
    }

    // Nothing to do when both sides are the same language.
    if (resolvedSource.code == target.code) {
      return TranslationResult(
        sourceText: trimmed,
        translatedText: trimmed,
        sourceLanguage: resolvedSource,
        targetLanguage: target,
        wasLanguageDetected: detected,
      );
    }

    await _ensurePacksReady(resolvedSource, target);

    final TranslateLanguage? from = BCP47Code.fromRawValue(resolvedSource.code);
    final TranslateLanguage? to = BCP47Code.fromRawValue(target.code);
    if (from == null || to == null) {
      throw const AppFailure(
        kind: AppFailureKind.unknown,
        message: "That language pair isn't supported yet.",
      );
    }

    try {
      final OnDeviceTranslator translator = _translatorFor(from, to);
      final String output = await translator.translateText(trimmed);
      return TranslationResult(
        sourceText: trimmed,
        translatedText: output,
        sourceLanguage: resolvedSource,
        targetLanguage: target,
        wasLanguageDetected: detected,
      );
    } catch (error) {
      throw ErrorMapper.map(
        error,
        fallback: "That translation didn't go through. Please try again.",
      );
    }
  }

  @override
  Future<Language?> detectLanguage(String text) async {
    if (text.trim().isEmpty) return null;
    try {
      final String code = await _identifier.identifyLanguage(text);
      if (code == _identifier.undeterminedLanguageCode) return null;
      // Detection returns tags such as `zh-Latn`; only the primary subtag maps
      // onto a translatable language.
      return LanguageCatalog.byCode(code.split('-').first);
    } catch (_) {
      // Detection is a convenience, never a hard failure: the caller falls
      // back to asking the user which language it is.
      return null;
    }
  }

  /// Verifies both packs are on the device, naming the missing one so the
  /// message can be specific rather than "a model is missing".
  Future<void> _ensurePacksReady(Language source, Language target) async {
    final List<Language> missing = <Language>[];
    for (final Language language in <Language>[source, target]) {
      if (!await _packService.isDownloaded(language.code)) {
        missing.add(language);
      }
    }
    if (missing.isEmpty) return;

    final String names = missing.map((Language l) => l.name).join(' and ');
    throw AppFailure(
      kind: AppFailureKind.languagePackMissing,
      message: missing.length == 1
          ? 'The $names language pack isn\'t on your device yet. '
                'Download it once and it works offline after that.'
          : 'The $names language packs aren\'t on your device yet. '
                'Download them once and they work offline after that.',
      actionLabel: 'Download',
    );
  }

  OnDeviceTranslator _translatorFor(TranslateLanguage from, TranslateLanguage to) {
    final String key = '${from.bcpCode}>${to.bcpCode}';
    if (_translatorKey == key && _translator != null) return _translator!;

    _translator?.close();
    _translator = OnDeviceTranslator(sourceLanguage: from, targetLanguage: to);
    _translatorKey = key;
    return _translator!;
  }

  @override
  Future<void> dispose() async {
    await _translator?.close();
    _translator = null;
    _translatorKey = null;
    await _identifier.close();
  }
}

/// Manages ML Kit's downloadable translation models.
///
/// The word "model" never reaches the UI — these are "language packs" there.
class MlKitLanguagePackService implements LanguagePackService {
  final OnDeviceTranslatorModelManager _manager =
      OnDeviceTranslatorModelManager();

  @override
  Future<bool> isDownloaded(String languageCode) async {
    try {
      return await _manager.isModelDownloaded(languageCode);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Set<String>> downloadedCodes() async {
    final Set<String> present = <String>{};
    // ML Kit exposes no "list installed models" call for translation, so the
    // catalogue is probed. The calls are cheap and run concurrently.
    const List<Language> languages = LanguageCatalog.all;
    final List<bool> results = await Future.wait(
      languages.map((Language l) => isDownloaded(l.code)),
    );
    for (int i = 0; i < languages.length; i++) {
      if (results[i]) present.add(languages[i].code);
    }
    return present;
  }

  @override
  Future<void> download(String languageCode) async {
    try {
      final bool ok = await _manager.downloadModel(
        languageCode,
        isWifiRequired: false,
      );
      if (!ok) {
        throw const AppFailure(
          kind: AppFailureKind.languagePackDownloadFailed,
          message: "That language pack couldn't be downloaded. "
              'Check your connection and try again.',
        );
      }
    } catch (error) {
      if (error is AppFailure) rethrow;
      throw ErrorMapper.map(
        error,
        fallback: "That language pack couldn't be downloaded. "
            'Check your connection and try again.',
      );
    }
  }

  @override
  Future<void> delete(String languageCode) async {
    try {
      await _manager.deleteModel(languageCode);
    } catch (error) {
      throw ErrorMapper.map(
        error,
        fallback: "That language pack couldn't be removed. Please try again.",
      );
    }
  }
}

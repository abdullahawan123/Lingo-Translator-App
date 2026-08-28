import 'package:flutter/foundation.dart';

import 'language.dart';

/// The outcome of one translation.
@immutable
class TranslationResult {
  const TranslationResult({
    required this.sourceText,
    required this.translatedText,
    required this.sourceLanguage,
    required this.targetLanguage,
    this.wasLanguageDetected = false,
  });

  final String sourceText;
  final String translatedText;

  /// The language actually used. When the user chose auto-detect this is the
  /// resolved language, never the auto sentinel.
  final Language sourceLanguage;
  final Language targetLanguage;

  /// True when [sourceLanguage] came from detection rather than user choice,
  /// so the UI can show "Detected: Spanish".
  final bool wasLanguageDetected;
}

/// Translates text between two languages.
///
/// This is the app's stable seam. V1 binds it to on-device ML Kit; a cloud or
/// AI-backed implementation can be swapped in later without any screen
/// changing, because no widget ever references an engine type.
abstract class TranslationService {
  /// Translates [text] from [source] into [target].
  ///
  /// When [source] is [kAutoDetectLanguage] the implementation detects the
  /// language first and reports it on the result.
  ///
  /// Throws an `AppFailure` — never a raw platform exception.
  Future<TranslationResult> translate({
    required String text,
    required Language source,
    required Language target,
  });

  /// Best guess at the language of [text], or null when undetermined.
  ///
  /// Never throws; returns null if detection is unavailable.
  Future<Language?> detectLanguage(String text);

  /// Releases any native resources held open.
  Future<void> dispose();
}

/// Manages the offline language packs an on-device engine needs.
///
/// Kept separate from [TranslationService] on purpose: a future cloud engine
/// has no packs at all, and this interface simply would not be registered.
abstract class LanguagePackService {
  /// Whether the pack for [languageCode] is present on the device.
  Future<bool> isDownloaded(String languageCode);

  /// The codes of every pack currently on the device.
  Future<Set<String>> downloadedCodes();

  /// Fetches a pack. Requires a network connection.
  ///
  /// Throws an `AppFailure` when the download cannot complete.
  Future<void> download(String languageCode);

  /// Removes a pack to reclaim storage.
  Future<void> delete(String languageCode);
}

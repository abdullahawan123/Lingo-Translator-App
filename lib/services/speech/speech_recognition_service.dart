import 'package:flutter/foundation.dart';

import '../../core/errors/app_failure.dart';
import '../translation/language.dart';

/// One recognition update from the microphone.
@immutable
class SpeechResult {
  const SpeechResult({required this.text, required this.isFinal});

  final String text;

  /// False for live partial guesses, true once the engine has settled.
  final bool isFinal;
}

/// Converts speech from the microphone into text.
///
/// Recognition happens through the platform's own recogniser, so it costs
/// nothing, though some devices route it through Google's servers.
abstract class SpeechRecognitionService {
  /// Live transcription updates while listening.
  Stream<SpeechResult> get results;

  /// True while the microphone is open.
  Stream<bool> get listening;

  /// Normalised 0..1 loudness, used to animate the microphone.
  Stream<double> get soundLevel;

  /// User-ready failures. Nothing raw ever reaches this stream.
  Stream<AppFailure> get failures;

  /// Whether this device has a usable recogniser at all.
  Future<bool> isAvailable();

  /// Whether the device can listen in [language].
  Future<bool> isLanguageSupported(Language language);

  /// Opens the microphone and starts transcribing in [language].
  ///
  /// Reports problems on [failures] rather than throwing, because listening is
  /// started from a button tap where a thrown error would be awkward to catch.
  Future<void> start(Language language);

  /// Stops listening and keeps the transcription so far.
  Future<void> stop();

  /// Stops listening and discards the transcription.
  Future<void> cancel();

  Future<void> dispose();
}

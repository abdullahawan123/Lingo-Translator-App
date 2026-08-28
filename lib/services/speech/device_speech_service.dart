import 'dart:async';

import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_failure.dart';
import '../../core/errors/error_mapper.dart';
import '../translation/language.dart';
import 'speech_recognition_service.dart';

/// Speech recognition using the platform recogniser via `speech_to_text`.
class DeviceSpeechService implements SpeechRecognitionService {
  final SpeechToText _speech = SpeechToText();

  final StreamController<SpeechResult> _results =
      StreamController<SpeechResult>.broadcast();
  final StreamController<bool> _listening = StreamController<bool>.broadcast();
  final StreamController<double> _levels = StreamController<double>.broadcast();
  final StreamController<AppFailure> _failures =
      StreamController<AppFailure>.broadcast();

  /// Locale ids reported by the device, cached because enumerating them is a
  /// slow platform call and the set never changes while the app runs.
  List<LocaleName>? _locales;

  bool _initialised = false;
  bool _disposed = false;

  @override
  Stream<SpeechResult> get results => _results.stream;

  @override
  Stream<bool> get listening => _listening.stream;

  @override
  Stream<double> get soundLevel => _levels.stream;

  @override
  Stream<AppFailure> get failures => _failures.stream;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _ensureInitialised();
    } catch (_) {
      return false;
    }
  }

  Future<bool> _ensureInitialised() async {
    if (_initialised) return true;
    _initialised = await _speech.initialize(
      onError: _handleError,
      onStatus: _handleStatus,
    );
    return _initialised;
  }

  void _handleError(SpeechRecognitionError error) {
    _emitListening(false);
    _emit(
      ErrorMapper.mapSpeechError(error.errorMsg, permanent: error.permanent),
    );
  }

  void _handleStatus(String status) {
    // The plugin reports "listening", "notListening" and "done".
    _emitListening(status == 'listening');
  }

  void _emit(AppFailure failure) {
    if (!_disposed && !_failures.isClosed) _failures.add(failure);
  }

  void _emitListening(bool value) {
    if (!_disposed && !_listening.isClosed) _listening.add(value);
  }

  @override
  Future<bool> isLanguageSupported(Language language) async {
    final String? localeId = await _bestLocaleFor(language);
    return localeId != null;
  }

  /// Finds the device locale that best matches [language].
  ///
  /// Prefers an exact match on the full locale, then any locale sharing the
  /// primary subtag, so Spanish still works on a device that only has `es-MX`.
  Future<String?> _bestLocaleFor(Language language) async {
    if (!await _ensureInitialised()) return null;
    _locales ??= await _speech.locales();

    String normalise(String value) => value.replaceAll('_', '-').toLowerCase();

    final String wanted = normalise(language.preferredLocale);
    final String subtag = language.code.toLowerCase();

    for (final LocaleName locale in _locales!) {
      if (normalise(locale.localeId) == wanted) return locale.localeId;
    }
    for (final LocaleName locale in _locales!) {
      if (normalise(locale.localeId).split('-').first == subtag) {
        return locale.localeId;
      }
    }
    return null;
  }

  @override
  Future<void> start(Language language) async {
    try {
      if (!await _ensureInitialised()) {
        _emit(
          const AppFailure(
            kind: AppFailureKind.microphoneUnavailable,
            message: "This device can't listen right now. "
                'Check that microphone access is turned on in Settings.',
            actionLabel: 'Open settings',
          ),
        );
        return;
      }

      if (_speech.isListening) await _speech.stop();

      final String? localeId = await _bestLocaleFor(language);
      if (localeId == null) {
        _emit(
          AppFailure(
            kind: AppFailureKind.speechUnsupportedLanguage,
            message: "This device can't listen in ${language.name} yet. "
                'You can still type instead.',
          ),
        );
        return;
      }

      await _speech.listen(
        onResult: _handleResult,
        onSoundLevelChange: _handleSoundLevel,
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
          listenFor: AppConstants.listenTimeout,
          pauseFor: AppConstants.listenPauseTimeout,
        ),
      );
      _emitListening(true);
    } catch (error) {
      _emitListening(false);
      _emit(
        ErrorMapper.map(
          error,
          fallback: "I couldn't start listening. Please try again.",
        ),
      );
    }
  }

  void _handleResult(SpeechRecognitionResult result) {
    if (_disposed || _results.isClosed) return;
    _results.add(
      SpeechResult(
        text: result.recognizedWords,
        isFinal: result.finalResult,
      ),
    );
  }

  void _handleSoundLevel(double level) {
    if (_disposed || _levels.isClosed) return;
    // Android reports roughly -2..10, iOS reports decibels. Clamping to a 0..1
    // band is enough for an animation and keeps both platforms comparable.
    _levels.add((level / 10).clamp(0.0, 1.0));
  }

  @override
  Future<void> stop() async {
    try {
      if (_speech.isListening) await _speech.stop();
    } catch (_) {
      // Already stopped; nothing the user needs to know about.
    }
    _emitListening(false);
  }

  @override
  Future<void> cancel() async {
    try {
      if (_speech.isListening) await _speech.cancel();
    } catch (_) {
      // As above.
    }
    _emitListening(false);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await cancel();
    await _results.close();
    await _listening.close();
    await _levels.close();
    await _failures.close();
  }
}

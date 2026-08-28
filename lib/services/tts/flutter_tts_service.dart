import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../core/errors/app_failure.dart';
import '../../core/errors/error_mapper.dart';
import '../translation/language.dart';
import 'text_to_speech_service.dart';

/// Device text-to-speech via the platform speech synthesiser.
class FlutterTtsService implements TextToSpeechService {
  FlutterTtsService() {
    _tts.setStartHandler(() => _emitSpeaking(true));
    _tts.setCompletionHandler(() => _emitSpeaking(false));
    _tts.setCancelHandler(() => _emitSpeaking(false));
    _tts.setErrorHandler((dynamic _) => _emitSpeaking(false));
    if (Platform.isIOS) {
      // Lets the app speak even when the ringer switch is silenced, which is
      // what a user showing a phrase to someone expects.
      _tts.setSharedInstance(true);
    }
  }

  final FlutterTts _tts = FlutterTts();
  final StreamController<bool> _speaking = StreamController<bool>.broadcast();

  /// Results of `isLanguageAvailable`, which is a slow platform call.
  final Map<String, bool> _supportCache = <String, bool>{};

  /// Every voice installed on the device, fetched once.
  ///
  /// The list only changes when the user installs a voice in the system
  /// settings, which means leaving the app, so caching it for the session is
  /// safe and saves a platform call on every single utterance.
  List<Map<String, String>>? _allVoices;

  /// Resolved voice per `locale|gender`, including the misses. A null value is
  /// meaningful: it records that the device has no such voice, so the lookup
  /// is not repeated on every phrase.
  final Map<String, Map<String, String>?> _voiceCache =
      <String, Map<String, String>?>{};

  bool _disposed = false;
  double _rate = 0.5;
  VoiceGender _voiceGender = VoiceGender.device;

  void _emitSpeaking(bool value) {
    if (!_disposed && !_speaking.isClosed) _speaking.add(value);
  }

  @override
  Stream<bool> get isSpeaking => _speaking.stream;

  @override
  Future<bool> isLanguageSupported(Language language) async {
    final String cacheKey = language.preferredLocale;
    final bool? cached = _supportCache[cacheKey];
    if (cached != null) return cached;

    bool supported = false;
    try {
      // Try the full locale first, then the bare subtag, since devices vary in
      // which form they report as installed.
      supported =
          await _tts.isLanguageAvailable(language.preferredLocale) == true;
      if (!supported) {
        supported = await _tts.isLanguageAvailable(language.code) == true;
      }
    } catch (_) {
      supported = false;
    }
    _supportCache[cacheKey] = supported;
    return supported;
  }

  @override
  Future<void> speak(String text, Language language) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return;

    if (!await isLanguageSupported(language)) {
      throw AppFailure(
        kind: AppFailureKind.speechUnsupportedLanguage,
        message:
            "This device can't say ${language.name} out loud yet. "
            'You can still show the translation on screen.',
      );
    }

    try {
      await _tts.stop();
      // Order matters: both platforms reset the selected voice when the
      // language changes, so the voice has to be chosen after it.
      await _tts.setLanguage(language.preferredLocale);
      await _applyVoice(language);
      await _tts.setSpeechRate(_rate);
      await _tts.setPitch(1.0);
      await _tts.speak(trimmed);
    } catch (error) {
      _emitSpeaking(false);
      throw ErrorMapper.map(
        error,
        fallback: "I couldn't play that out loud. Please try again.",
      );
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Stopping when nothing is playing is not an error worth surfacing.
    }
    _emitSpeaking(false);
  }

  @override
  Future<void> setRate(double rate) async {
    // Platform rates are not linear; 0.5 is normal speed on both platforms, so
    // the settings slider maps 0.25..1.0 onto the same range.
    _rate = rate.clamp(0.25, 1.0);
    try {
      await _tts.setSpeechRate(_rate);
    } catch (_) {
      // Applied again on the next speak() call.
    }
  }

  @override
  Future<void> setVoiceGender(VoiceGender gender) async {
    _voiceGender = gender;
    if (gender == VoiceGender.device) {
      try {
        await _tts.clearVoice();
      } catch (_) {
        // Not every engine implements it; the next speak() sets the language
        // again anyway, which resets the voice on both platforms.
      }
    }
  }

  @override
  Future<VoiceOptions> availableVoices(Language language) async {
    final List<Map<String, String>> voices = await _voicesFor(language);
    final Set<VoiceGender> available = <VoiceGender>{VoiceGender.device};
    bool isLabelled = false;

    for (final Map<String, String> voice in voices) {
      final VoiceGender? gender = genderOfVoice(voice);
      if (gender != null) {
        isLabelled = true;
        available.add(gender);
      }
    }

    return VoiceOptions(
      available: available,
      // With no voices at all there is nothing to be wrong about, so this
      // reads as "labelled" and the screen falls back to its plain wording
      // rather than blaming the device for something it was never asked.
      isLabelled: isLabelled || voices.isEmpty,
      voiceCount: voices.length,
    );
  }

  /// Selects the voice matching the current preference, if there is one.
  Future<void> _applyVoice(Language language) async {
    if (_voiceGender == VoiceGender.device) return;

    final String key = '${language.preferredLocale}|${_voiceGender.name}';
    final Map<String, String>? voice = _voiceCache.containsKey(key)
        ? _voiceCache[key]
        : _voiceCache[key] = await _pickVoice(language, _voiceGender);

    // No match means the device simply has one voice for this language. That
    // is not a failure worth telling anyone about — it speaks as it always did.
    if (voice == null) return;

    try {
      await _tts.setVoice(voice);
    } catch (_) {
      // Same reasoning: a rejected voice still leaves a working default.
    }
  }

  /// The best installed voice of [gender] for [language].
  Future<Map<String, String>?> _pickVoice(
    Language language,
    VoiceGender gender,
  ) async {
    final List<Map<String, String>> candidates = (await _voicesFor(
      language,
    )).where((Map<String, String> v) => genderOfVoice(v) == gender).toList();
    if (candidates.isEmpty) return null;

    // Prefer a voice that works offline, then the best-sounding one. A
    // network voice would silently stop working on the plane, which is the
    // exact situation this app is built for.
    candidates.sort((Map<String, String> a, Map<String, String> b) {
      final int offline = _offlineRank(a).compareTo(_offlineRank(b));
      if (offline != 0) return offline;
      return _qualityRank(b).compareTo(_qualityRank(a));
    });

    final Map<String, String> chosen = candidates.first;
    // setVoice matches on name + locale (Android) or identifier (iOS), so the
    // map is passed through with only the keys those need.
    return <String, String>{
      'name': chosen['name'] ?? '',
      'locale': chosen['locale'] ?? language.preferredLocale,
      if (chosen['identifier'] != null) 'identifier': chosen['identifier']!,
    };
  }

  /// Voices whose locale matches [language].
  ///
  /// Falls back to matching the primary subtag, because a device set up for
  /// `es-MX` should still offer its voices when the app asks for `es-ES`.
  Future<List<Map<String, String>>> _voicesFor(Language language) async {
    final List<Map<String, String>> all = await _voices();
    final String wanted = language.preferredLocale.toLowerCase();
    final String subtag = language.code.toLowerCase();

    String localeOf(Map<String, String> v) =>
        (v['locale'] ?? '').toLowerCase().replaceAll('_', '-');

    // Android lists voices that are not on the device — `notInstalled` in the
    // feature list — and setting one leaves the default in place. They are no
    // use to anybody here, so they never reach the count or the picker.
    bool isInstalled(Map<String, String> v) =>
        !(v['features'] ?? '').contains('notInstalled');

    final List<Map<String, String>> installed = all.where(isInstalled).toList();

    final List<Map<String, String>> exact = installed
        .where((Map<String, String> v) => localeOf(v) == wanted)
        .toList();
    if (exact.isNotEmpty) return exact;

    return installed
        .where(
          (Map<String, String> v) => localeOf(v).split('-').first == subtag,
        )
        .toList();
  }

  Future<List<Map<String, String>>> _voices() async {
    final List<Map<String, String>>? cached = _allVoices;
    if (cached != null) return cached;

    List<Map<String, String>> voices = <Map<String, String>>[];
    try {
      final dynamic raw = await _tts.getVoices;
      if (raw is List) {
        voices = raw.whereType<Map<Object?, Object?>>().map((
          Map<Object?, Object?> voice,
        ) {
          return <String, String>{
            for (final MapEntry<Object?, Object?> e in voice.entries)
              if (e.key != null && e.value != null)
                e.key.toString(): e.value.toString(),
          };
        }).toList();
      }
    } catch (_) {
      // Some engines and most emulators do not implement getVoices. Without a
      // list there is nothing to choose from, which is handled everywhere as
      // "use the device default".
    }
    return _allVoices = voices;
  }

  /// Works out whether a voice is a man's or a woman's.
  ///
  /// iOS 17 and newer report this directly. Android reports nothing, but
  /// Google's voice names carry it — `en-us-x-sfg#female_1-local` — so the
  /// name is the fallback. Voices that say neither are left unclassified
  /// rather than guessed at.
  ///
  /// Exposed for tests because it is the one piece of this class that is pure
  /// logic rather than a platform call, and the one most likely to be wrong.
  @visibleForTesting
  static VoiceGender? genderOfVoice(Map<String, String> voice) {
    switch ((voice['gender'] ?? '').toLowerCase()) {
      case 'female':
        return VoiceGender.female;
      case 'male':
        return VoiceGender.male;
    }

    final String name = (voice['name'] ?? '').toLowerCase();
    // "female" contains "male", so it has to be ruled out first.
    if (name.contains('female') || name.contains('woman')) {
      return VoiceGender.female;
    }
    // "man" is only taken as a whole word, so locales like `ro` (Romanian)
    // and names containing "germany" are not misread.
    if (name.contains('male') ||
        RegExp(r'(^|[^a-z])man([^a-z]|$)').hasMatch(name)) {
      return VoiceGender.male;
    }
    return null;
  }

  /// 0 for voices that work offline, 1 for those needing a connection.
  int _offlineRank(Map<String, String> voice) =>
      voice['network_required'] == '1' ? 1 : 0;

  int _qualityRank(Map<String, String> voice) {
    switch ((voice['quality'] ?? '').toLowerCase()) {
      case 'very high':
      case 'premium':
        return 4;
      case 'high':
      case 'enhanced':
        return 3;
      case 'normal':
      case 'default':
        return 2;
      case 'low':
        return 1;
      default:
        return 0;
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await stop();
    await _speaking.close();
  }
}

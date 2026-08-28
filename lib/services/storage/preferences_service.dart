import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../tts/text_to_speech_service.dart';

/// Everything the user has chosen in Settings, plus the small amount of state
/// that should survive a restart (last used languages, recents).
///
/// Reads are synchronous against an in-memory snapshot so that building a
/// screen never has to await preferences.
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static Future<PreferencesService> create() async {
    return PreferencesService(await SharedPreferences.getInstance());
  }

  ThemeMode get themeMode {
    switch (_prefs.getString(PrefKeys.themeMode)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(PrefKeys.themeMode, mode.name);

  String? get sourceLanguageCode => _prefs.getString(PrefKeys.sourceLanguage);

  Future<void> setSourceLanguageCode(String code) =>
      _prefs.setString(PrefKeys.sourceLanguage, code);

  String? get targetLanguageCode => _prefs.getString(PrefKeys.targetLanguage);

  Future<void> setTargetLanguageCode(String code) =>
      _prefs.setString(PrefKeys.targetLanguage, code);

  bool get autoSpeak => _prefs.getBool(PrefKeys.autoSpeak) ?? false;

  Future<void> setAutoSpeak(bool value) =>
      _prefs.setBool(PrefKeys.autoSpeak, value);

  bool get saveHistory => _prefs.getBool(PrefKeys.saveHistory) ?? true;

  Future<void> setSaveHistory(bool value) =>
      _prefs.setBool(PrefKeys.saveHistory, value);

  /// 0.25 (slow) to 1.0 (fast); 0.5 is the platform's normal speed.
  double get speechRate => _prefs.getDouble(PrefKeys.speechRate) ?? 0.5;

  Future<void> setSpeechRate(double value) =>
      _prefs.setDouble(PrefKeys.speechRate, value.clamp(0.25, 1.0));

  /// Which voice to read translations with.
  ///
  /// Stored by name so that adding a value later cannot silently reinterpret
  /// somebody's saved choice, the way an index would.
  VoiceGender get voiceGender {
    final String? saved = _prefs.getString(PrefKeys.voiceGender);
    return VoiceGender.values.firstWhere(
      (VoiceGender gender) => gender.name == saved,
      orElse: () => VoiceGender.device,
    );
  }

  Future<void> setVoiceGender(VoiceGender gender) =>
      _prefs.setString(PrefKeys.voiceGender, gender.name);

  /// Whether the app may use the device's location to fetch the local language
  /// pack ahead of time. On by default, but nothing happens until the user has
  /// also granted the OS permission.
  bool get localPackAuto => _prefs.getBool(PrefKeys.localPackAuto) ?? true;

  Future<void> setLocalPackAuto(bool value) =>
      _prefs.setBool(PrefKeys.localPackAuto, value);

  /// The last country the local pack was prepared for.
  ///
  /// Stored so that arriving somewhere new triggers a fresh download while
  /// relaunching in the same country does not.
  String? get localPackCountry => _prefs.getString(PrefKeys.localPackCountry);

  Future<void> setLocalPackCountry(String code) =>
      _prefs.setString(PrefKeys.localPackCountry, code);

  Future<void> clearLocalPackCountry() =>
      _prefs.remove(PrefKeys.localPackCountry);

  /// Whether the location permission has been asked for at least once.
  ///
  /// The OS only shows its prompt once, so this is what stops the app from
  /// re-offering something the user has already declined.
  bool get localPackAsked => _prefs.getBool(PrefKeys.localPackAsked) ?? false;

  Future<void> setLocalPackAsked(bool value) =>
      _prefs.setBool(PrefKeys.localPackAsked, value);

  /// Whether the widely spoken languages in [AppConstants.offlineStarterCodes]
  /// are fetched alongside the local one, so that the app is useful offline
  /// even somewhere the local language was never the point.
  ///
  /// On by default, but see the local-pack controller: these are only fetched
  /// unprompted over Wi-Fi, because six packs is a great deal of somebody's
  /// roaming allowance to spend without asking.
  bool get popularPacksAuto => _prefs.getBool(PrefKeys.popularPacks) ?? true;

  Future<void> setPopularPacksAuto(bool value) =>
      _prefs.setBool(PrefKeys.popularPacks, value);

  /// Packs the user has deleted by hand.
  ///
  /// Without this the automatic downloads and the user would argue: every
  /// launch would put back the pack they removed to free up space last night.
  /// Downloading one again, from anywhere, clears its entry.
  Set<String> get removedPackCodes =>
      (_prefs.getStringList(PrefKeys.removedPacks) ?? const <String>[]).toSet();

  Future<void> rememberRemovedPack(String code) async {
    final Set<String> removed = removedPackCodes..add(code);
    await _prefs.setStringList(PrefKeys.removedPacks, removed.toList());
  }

  Future<void> forgetRemovedPack(String code) async {
    final Set<String> removed = removedPackCodes;
    if (!removed.remove(code)) return;
    await _prefs.setStringList(PrefKeys.removedPacks, removed.toList());
  }

  /// Most recently used language codes, newest first.
  List<String> get recentLanguageCodes =>
      _prefs.getStringList(PrefKeys.recentLanguages) ?? const <String>[];

  /// Records [code] as just used, keeping the list short and duplicate-free.
  Future<void> pushRecentLanguage(String code) async {
    final List<String> recents = <String>[
      code,
      ...recentLanguageCodes.where((String existing) => existing != code),
    ];
    await _prefs.setStringList(
      PrefKeys.recentLanguages,
      recents.take(AppConstants.recentLanguageLimit).toList(),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/service_providers.dart';
import '../../../../services/storage/preferences_service.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/tts/text_to_speech_service.dart';
import '../../../translation/presentation/state/language_controller.dart';
import '../../../travel/presentation/state/local_pack_controller.dart';

/// Everything the user can change in Settings.
@immutable
class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.autoSpeak,
    required this.speechRate,
    required this.voiceGender,
    required this.saveHistory,
    required this.localPackAuto,
    required this.popularPacksAuto,
  });

  final ThemeMode themeMode;

  /// Speak each translation as soon as it appears.
  final bool autoSpeak;

  /// 0.25 (slow) to 1.0 (fast).
  final double speechRate;

  /// Which of the device's voices reads translations aloud.
  final VoiceGender voiceGender;

  /// When false, nothing is written to the history table at all.
  final bool saveHistory;

  /// Use the device's location to download the local language pack before the
  /// user needs it.
  final bool localPackAuto;

  /// Also keep a short list of widely spoken languages on the device, so the
  /// app is useful offline away from wherever the user happens to be.
  final bool popularPacksAuto;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? autoSpeak,
    double? speechRate,
    VoiceGender? voiceGender,
    bool? saveHistory,
    bool? localPackAuto,
    bool? popularPacksAuto,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      autoSpeak: autoSpeak ?? this.autoSpeak,
      speechRate: speechRate ?? this.speechRate,
      voiceGender: voiceGender ?? this.voiceGender,
      saveHistory: saveHistory ?? this.saveHistory,
      localPackAuto: localPackAuto ?? this.localPackAuto,
      popularPacksAuto: popularPacksAuto ?? this.popularPacksAuto,
    );
  }
}

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final PreferencesService prefs = ref.watch(preferencesServiceProvider);
    return AppSettings(
      themeMode: prefs.themeMode,
      autoSpeak: prefs.autoSpeak,
      speechRate: prefs.speechRate,
      voiceGender: prefs.voiceGender,
      saveHistory: prefs.saveHistory,
      localPackAuto: prefs.localPackAuto,
      popularPacksAuto: prefs.popularPacksAuto,
    );
  }

  PreferencesService get _prefs => ref.read(preferencesServiceProvider);

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setThemeMode(mode);
  }

  Future<void> setAutoSpeak(bool value) async {
    state = state.copyWith(autoSpeak: value);
    await _prefs.setAutoSpeak(value);
  }

  Future<void> setSpeechRate(double value) async {
    state = state.copyWith(speechRate: value);
    await _prefs.setSpeechRate(value);
    // Apply immediately so the preview the user hears matches the slider.
    await ref.read(ttsServiceProvider).setRate(value);
  }

  Future<void> setVoiceGender(VoiceGender value) async {
    state = state.copyWith(voiceGender: value);
    await _prefs.setVoiceGender(value);
    // Applied to the engine immediately, so the preview button and the next
    // translation both use it without a restart.
    await ref.read(ttsServiceProvider).setVoiceGender(value);
  }

  Future<void> setSaveHistory(bool value) async {
    state = state.copyWith(saveHistory: value);
    await _prefs.setSaveHistory(value);
  }

  Future<void> setLocalPackAuto(bool value) async {
    state = state.copyWith(localPackAuto: value);
    await _prefs.setLocalPackAuto(value);
    // Turning it back on should act on the current country straight away,
    // rather than waiting for the next launch.
    if (value) {
      await ref.read(localPackProvider.notifier).prepare();
    } else {
      ref.invalidate(localPackProvider);
    }
  }

  Future<void> setPopularPacksAuto(bool value) async {
    state = state.copyWith(popularPacksAuto: value);
    await _prefs.setPopularPacksAuto(value);
    // Turning it on should act now rather than at the next launch. Turning it
    // off only stops future downloads: packs already on the device are the
    // user's, and are removed from the packs screen, not from here.
    if (value) await ref.read(localPackProvider.notifier).prepare();
  }
}

final NotifierProvider<SettingsController, AppSettings> settingsProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// Which voices the device has for the language translations are read in.
///
/// Watched by the voice selector so it can say when a choice will make no
/// difference, rather than offering a control that quietly does nothing. It
/// re-resolves whenever the target language changes.
final FutureProvider<VoiceOptions> availableVoicesProvider =
    FutureProvider<VoiceOptions>((Ref ref) async {
      final Language target = ref.watch(languageProvider).target;
      return ref.watch(ttsServiceProvider).availableVoices(target);
    });

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/history/data/sqflite_history_repository.dart';
import '../../features/history/domain/history_repository.dart';
import '../../features/phrasebook/data/sqflite_phrase_favorites_repository.dart';
import '../../features/phrasebook/domain/phrase_repository.dart';
import '../../services/ads/ad_service.dart';
import '../../services/ads/admob_ad_service.dart';
import '../../services/location/device_location_service.dart';
import '../../services/location/location_service.dart';
import '../../services/ocr/mlkit_ocr_service.dart';
import '../../services/ocr/ocr_service.dart';
import '../../services/speech/device_speech_service.dart';
import '../../services/speech/speech_recognition_service.dart';
import '../../services/storage/app_database.dart';
import '../../services/storage/preferences_service.dart';
import '../../services/translation/mlkit_translation_service.dart';
import '../../services/translation/translation_service.dart';
import '../../services/tts/flutter_tts_service.dart';
import '../../services/tts/text_to_speech_service.dart';

/// Wiring for every service and repository.
///
/// Screens depend on the abstract types declared here, never on the concrete
/// implementations, which is what lets a cloud translation engine be swapped in
/// later by changing this one file.

/// Supplied by `main()` once shared preferences has loaded, so the rest of the
/// app can read settings synchronously.
final Provider<PreferencesService> preferencesServiceProvider =
    Provider<PreferencesService>((Ref ref) {
      throw UnimplementedError(
        'preferencesServiceProvider must be overridden in main()',
      );
    });

final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>(
  (Ref ref) => AppDatabase.instance,
);

final Provider<HistoryRepository> historyRepositoryProvider =
    Provider<HistoryRepository>((Ref ref) {
      return SqfliteHistoryRepository(ref.watch(appDatabaseProvider));
    });

final Provider<PhraseFavoritesRepository> phraseFavoritesRepositoryProvider =
    Provider<PhraseFavoritesRepository>((Ref ref) {
      return SqflitePhraseFavoritesRepository(ref.watch(appDatabaseProvider));
    });

final Provider<LanguagePackService> languagePackServiceProvider =
    Provider<LanguagePackService>((Ref ref) => MlKitLanguagePackService());

final Provider<TranslationService> translationServiceProvider =
    Provider<TranslationService>((Ref ref) {
      final MlKitTranslationService service = MlKitTranslationService(
        packService: ref.watch(languagePackServiceProvider),
      );
      // Native translator handles must be released or they leak across hot
      // restarts and language changes.
      ref.onDispose(service.dispose);
      return service;
    });

final Provider<TextToSpeechService> ttsServiceProvider =
    Provider<TextToSpeechService>((Ref ref) {
      final FlutterTtsService service = FlutterTtsService();
      // Apply the saved speaking speed and voice straight away, so the first
      // thing the user hears already matches what Settings says.
      final PreferencesService prefs = ref.watch(preferencesServiceProvider);
      service.setRate(prefs.speechRate);
      service.setVoiceGender(prefs.voiceGender);
      ref.onDispose(service.dispose);
      return service;
    });

final Provider<SpeechRecognitionService> speechServiceProvider =
    Provider<SpeechRecognitionService>((Ref ref) {
      final DeviceSpeechService service = DeviceSpeechService();
      ref.onDispose(service.dispose);
      return service;
    });

final Provider<LocationService> locationServiceProvider =
    Provider<LocationService>((Ref ref) => DeviceLocationService());

final Provider<OcrService> ocrServiceProvider = Provider<OcrService>((Ref ref) {
  final MlKitOcrService service = MlKitOcrService();
  ref.onDispose(service.dispose);
  return service;
});

final Provider<AdService> adServiceProvider = Provider<AdService>((Ref ref) {
  final AdMobAdService service = AdMobAdService();
  ref.onDispose(service.dispose);
  return service;
});

/// Whether the device currently has a network connection.
///
/// Used only to explain features that genuinely need connectivity — translation
/// itself keeps working offline, so this never blocks the main flow.
final StreamProvider<bool> connectivityProvider = StreamProvider<bool>((
  Ref ref,
) async* {
  final Connectivity connectivity = Connectivity();

  bool isOnline(List<ConnectivityResult> results) =>
      results.any((ConnectivityResult r) => r != ConnectivityResult.none);

  try {
    yield isOnline(await connectivity.checkConnectivity());
  } catch (_) {
    // If connectivity can't be determined, assume online rather than showing a
    // misleading offline badge.
    yield true;
  }

  yield* connectivity.onConnectivityChanged.map(isOnline);
});

/// Whether the current connection is one a large download is free on.
///
/// A language pack runs to tens of megabytes, and the people this app is built
/// for are frequently abroad on someone else's network. So the packs that are
/// merely nice to have wait for Wi-Fi, and only the language of wherever the
/// user actually is is fetched over mobile data.
///
/// Unknown counts as metered: guessing wrong in that direction costs the user
/// a tap, and guessing wrong in the other costs them money.
final StreamProvider<bool> unmeteredConnectionProvider = StreamProvider<bool>((
  Ref ref,
) async* {
  final Connectivity connectivity = Connectivity();

  bool isUnmetered(List<ConnectivityResult> results) => results.any(
    (ConnectivityResult r) =>
        r == ConnectivityResult.wifi || r == ConnectivityResult.ethernet,
  );

  try {
    yield isUnmetered(await connectivity.checkConnectivity());
  } catch (_) {
    yield false;
  }

  yield* connectivity.onConnectivityChanged.map(isUnmetered);
});

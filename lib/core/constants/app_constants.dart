import 'dart:io' show Platform;

/// Static, app-wide values. Anything a designer or product owner might want to
/// tweak lives here rather than being scattered through widget files.
class AppConstants {
  const AppConstants._();

  static const String appName = 'Lingo';
  static const String appTagline = 'Understand each other, anywhere.';

  /// Upper bound on a single translation request. ML Kit handles longer input,
  /// but very long text makes the on-screen result unreadable and slow.
  static const int maxInputCharacters = 1000;

  /// Number of recently used languages surfaced at the top of the picker.
  static const int recentLanguageLimit = 6;

  /// Languages fetched ahead of time, on top of whichever one is spoken where
  /// the user is, so that an app opened with no signal is still useful.
  ///
  /// Deliberately short. A pack costs roughly [languagePackSizeMb] of the
  /// user's storage and data allowance, so this is the set that covers the most
  /// travellers rather than the most languages.
  static const List<String> offlineStarterCodes = <String>[
    'en', 'es', 'fr', 'de', 'zh', 'ar',
  ];

  /// Rough size of one language pack. ML Kit publishes no exact figure and it
  /// varies by language, so this is only ever used to warn before a download,
  /// never to report what something actually cost.
  static const int languagePackSizeMb = 30;

  /// How many history rows the list loads per page.
  static const int historyPageSize = 40;

  /// Speech input stops automatically after this much total time, or after
  /// this much silence, whichever comes first.
  static const Duration listenTimeout = Duration(seconds: 30);
  static const Duration listenPauseTimeout = Duration(seconds: 4);
}

/// Google's official test ad units. Real unit IDs are injected at build time
/// (see README) so that no revenue-bearing ID is committed to source control.
class AdConstants {
  const AdConstants._();

  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testInterstitialIos =
      'ca-app-pub-3940256099942544/4411468910';

  /// Overridden with `--dart-define=ADMOB_BANNER_ID=...` for release builds.
  static const String _bannerOverride = String.fromEnvironment(
    'ADMOB_BANNER_ID',
  );
  static const String _interstitialOverride = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_ID',
  );

  static String get bannerAdUnitId {
    if (_bannerOverride.isNotEmpty) return _bannerOverride;
    return Platform.isIOS ? _testBannerIos : _testBannerAndroid;
  }

  static String get interstitialAdUnitId {
    if (_interstitialOverride.isNotEmpty) return _interstitialOverride;
    return Platform.isIOS ? _testInterstitialIos : _testInterstitialAndroid;
  }

  /// True when the app is running on Google's test inventory, which the
  /// settings screen shows so a tester never mistakes a test ad for a real one.
  static bool get usingTestAds => _bannerOverride.isEmpty;

  /// Minimum gap between interstitials, so ads never feel relentless.
  static const Duration interstitialCooldown = Duration(minutes: 4);

  /// Number of translations before an interstitial becomes eligible at all.
  static const int translationsBeforeInterstitial = 12;
}

/// Keys for values persisted in shared preferences.
class PrefKeys {
  const PrefKeys._();

  static const String themeMode = 'theme_mode';
  static const String sourceLanguage = 'source_language';
  static const String targetLanguage = 'target_language';
  static const String autoDetect = 'auto_detect';
  static const String autoSpeak = 'auto_speak';
  static const String speechRate = 'speech_rate';
  static const String voiceGender = 'voice_gender';
  static const String recentLanguages = 'recent_languages';
  static const String saveHistory = 'save_history';
  static const String localPackAuto = 'local_pack_auto';
  static const String localPackCountry = 'local_pack_country';
  static const String localPackAsked = 'local_pack_asked';
  static const String popularPacks = 'popular_packs';
  static const String removedPacks = 'removed_packs';
}

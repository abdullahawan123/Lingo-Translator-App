import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/constants/app_constants.dart';
import 'ad_service.dart';

/// AdMob-backed implementation.
///
/// Only this file and the banner widget import `google_mobile_ads`, so
/// replacing the ad network later touches two files.
class AdMobAdService implements AdService {
  bool _initialised = false;
  InterstitialAd? _interstitial;
  bool _loadingInterstitial = false;

  int _translationsSinceLastAd = 0;
  DateTime? _lastInterstitialShown;

  /// Whether this platform has an AdMob SDK at all. Desktop builds used during
  /// development simply run without ads instead of crashing.
  static bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  bool get adsEnabled => isSupported;

  @override
  bool get usingTestAds => AdConstants.usingTestAds;

  @override
  Future<void> initialize() async {
    if (_initialised || !isSupported) return;
    _initialised = true;
    await MobileAds.instance.initialize();
    _preloadInterstitial();
  }

  @override
  void recordTranslation() {
    _translationsSinceLastAd++;
    // Warm one up ahead of time so the ad, when it does show, appears instantly.
    if (_translationsSinceLastAd >=
        AdConstants.translationsBeforeInterstitial - 2) {
      _preloadInterstitial();
    }
  }

  void _preloadInterstitial() {
    if (!isSupported || _interstitial != null || _loadingInterstitial) return;
    _loadingInterstitial = true;

    InterstitialAd.load(
      adUnitId: AdConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (LoadAdError error) {
          _loadingInterstitial = false;
          _interstitial = null;
          // A failed ad load is never surfaced to the user; the app simply
          // carries on without an ad.
          debugPrint('Interstitial failed to load: ${error.code}');
        },
      ),
    );
  }

  @override
  Future<void> maybeShowInterstitial() async {
    if (!adsEnabled) return;

    if (_translationsSinceLastAd < AdConstants.translationsBeforeInterstitial) {
      return;
    }

    final DateTime? last = _lastInterstitialShown;
    if (last != null &&
        DateTime.now().difference(last) < AdConstants.interstitialCooldown) {
      return;
    }

    final InterstitialAd? ad = _interstitial;
    if (ad == null) {
      _preloadInterstitial();
      return;
    }

    _interstitial = null;
    _translationsSinceLastAd = 0;
    _lastInterstitialShown = DateTime.now();

    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdDismissedFullScreenContent: (InterstitialAd ad) {
        ad.dispose();
        _preloadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (InterstitialAd ad, AdError error) {
        ad.dispose();
        _preloadInterstitial();
      },
    );

    await ad.show();
  }

  @override
  Future<void> dispose() async {
    await _interstitial?.dispose();
    _interstitial = null;
  }
}

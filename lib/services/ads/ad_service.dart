/// Monetisation, kept behind an interface so no screen contains ad logic.
///
/// The rules the product cares about — never interrupt voice or camera, never
/// fire on launch, never fire straight after a meaningful action — are enforced
/// here rather than being re-implemented per screen.
abstract class AdService {
  /// Prepares the ad SDK. Safe to call more than once.
  Future<void> initialize();

  /// Whether ads should be shown at all.
  ///
  /// Always true in V1. The future premium tier flips this to false and every
  /// ad slot disappears without any screen changing.
  bool get adsEnabled;

  /// Whether the app is currently running against Google's test inventory.
  bool get usingTestAds;

  /// Records that a translation finished, which is what makes an interstitial
  /// eligible after enough activity.
  void recordTranslation();

  /// Shows a full-screen ad only if every guard passes: ads enabled, cooldown
  /// elapsed, enough translations since the last one, and an ad already loaded.
  ///
  /// Callers never need to check anything themselves, and this is deliberately
  /// not called from voice, camera or conversation flows.
  Future<void> maybeShowInterstitial();

  Future<void> dispose();
}

/// Used on platforms without an ads SDK, and in tests.
class NoOpAdService implements AdService {
  const NoOpAdService();

  @override
  Future<void> initialize() async {}

  @override
  bool get adsEnabled => false;

  @override
  bool get usingTestAds => false;

  @override
  void recordTranslation() {}

  @override
  Future<void> maybeShowInterstitial() async {}

  @override
  Future<void> dispose() async {}
}

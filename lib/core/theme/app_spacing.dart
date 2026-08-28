/// Spacing, radius and sizing scale.
///
/// Every gap in the app should come from this scale so that rhythm stays
/// consistent and no magic numbers end up in widget files.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;

  /// Horizontal padding used by every screen body.
  static const double screenPadding = 20;
}

class AppRadius {
  const AppRadius._();

  static const double sm = 10;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 28;
  static const double pill = 999;
}

class AppSizes {
  const AppSizes._();

  /// Material's minimum recommended touch target.
  static const double minTapTarget = 48;

  /// The large primary microphone used in voice and conversation modes.
  static const double micButtonLarge = 88;
  static const double micButtonMedium = 64;

  /// Height reserved for the banner ad slot so the layout doesn't jump when an
  /// ad loads or fails to load.
  static const double bannerAdHeight = 50;
}

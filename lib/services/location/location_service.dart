/// How much of the user's location the app is allowed to see.
///
/// Deliberately coarser than the platform enums: the app only ever needs to
/// know whether it may look up a country, and whether asking again is worth
/// doing, so the many "denied" variants collapse into three cases.
enum LocationAccess {
  /// Location can be read now.
  granted,

  /// Not granted, but the user has not permanently refused — asking is fair.
  askable,

  /// Permanently denied, or location is switched off at the OS level. Asking
  /// again would do nothing, so the UI must offer Settings instead.
  blocked,
}

/// Where the device is, reduced to the only thing this app needs.
///
/// Nothing finer than a country is ever kept: the feature exists to guess which
/// language pack to fetch, and a country answers that completely.
abstract class LocationService {
  /// Current permission state, without prompting.
  Future<LocationAccess> access();

  /// Prompts for permission if that is still possible, and reports the result.
  Future<LocationAccess> requestAccess();

  /// The ISO 3166-1 alpha-2 country code the device is in, upper case.
  ///
  /// Returns null when it cannot be determined — no permission, no fix, or no
  /// reverse-geocoding service. Callers treat null as "don't know" and carry
  /// on; this is never an error the user needs to see.
  Future<String?> currentCountryCode();

  /// The country the device's own locale settings imply, e.g. `GB` for
  /// `en_GB`.
  ///
  /// Needs no permission and no network, so it is the fallback when the real
  /// location is unavailable. It says where the phone was set up rather than
  /// where it is, which is right often enough to be worth using.
  String? localeCountryCode();
}

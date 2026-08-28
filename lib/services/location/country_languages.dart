import '../translation/language.dart';
import '../translation/language_catalog.dart';

/// Maps a country to the language a traveller there most needs.
///
/// This is a travel aid, not a census. Where a country has several official
/// languages the entry is the one that gets a visitor furthest — Swiss German
/// over French, Mandarin over Cantonese — and where the majority language is
/// not one the app can translate, the most useful supported lingua franca is
/// used instead (Kazakhstan → Russian, Nigeria → English). Countries with no
/// reasonable supported answer are simply absent, and the feature stays quiet.
class CountryLanguages {
  const CountryLanguages._();

  /// ISO 3166-1 alpha-2 country code → BCP-47 language subtag.
  static const Map<String, String> _byCountry = <String, String>{
    // Europe
    'AD': 'ca', 'AL': 'sq', 'AT': 'de', 'BA': 'hr', 'BE': 'nl', 'BG': 'bg',
    'BY': 'be', 'CH': 'de', 'CY': 'el', 'CZ': 'cs', 'DE': 'de', 'DK': 'da',
    'EE': 'et', 'ES': 'es', 'FI': 'fi', 'FR': 'fr', 'GB': 'en', 'GE': 'ka',
    'GR': 'el', 'HR': 'hr', 'HU': 'hu', 'IE': 'en', 'IS': 'is', 'IT': 'it',
    'LT': 'lt', 'LU': 'fr', 'LV': 'lv', 'MC': 'fr', 'MD': 'ro', 'ME': 'hr',
    'MK': 'mk', 'MT': 'mt', 'NL': 'nl', 'NO': 'no', 'PL': 'pl', 'PT': 'pt',
    'RO': 'ro', 'RS': 'hr', 'RU': 'ru', 'SE': 'sv', 'SI': 'sl', 'SK': 'sk',
    'SM': 'it', 'UA': 'uk', 'VA': 'it', 'XK': 'sq',

    // Middle East and North Africa
    'AE': 'ar', 'BH': 'ar', 'DZ': 'ar', 'EG': 'ar', 'IL': 'he', 'IQ': 'ar',
    'IR': 'fa', 'JO': 'ar', 'KW': 'ar', 'LB': 'ar', 'LY': 'ar', 'MA': 'ar',
    'OM': 'ar', 'PS': 'ar', 'QA': 'ar', 'SA': 'ar', 'SD': 'ar', 'SY': 'ar',
    'TN': 'ar', 'TR': 'tr', 'YE': 'ar',

    // Sub-Saharan Africa
    'AO': 'pt', 'BI': 'sw', 'BJ': 'fr', 'BF': 'fr', 'CD': 'fr', 'CG': 'fr',
    'CI': 'fr', 'CM': 'fr', 'CV': 'pt', 'GA': 'fr', 'GH': 'en', 'GN': 'fr',
    'GQ': 'es', 'KE': 'sw', 'MG': 'fr', 'ML': 'fr', 'MU': 'fr', 'MZ': 'pt',
    'NE': 'fr', 'NG': 'en', 'RW': 'sw', 'SC': 'fr', 'SN': 'fr', 'SO': 'sw',
    'ST': 'pt', 'TD': 'fr', 'TG': 'fr', 'TZ': 'sw', 'UG': 'sw', 'ZA': 'af',
    'ZM': 'en', 'ZW': 'en',

    // Asia
    'AF': 'fa', 'AM': 'ru', 'AZ': 'tr', 'BD': 'bn', 'BN': 'ms', 'BT': 'hi',
    'CN': 'zh', 'HK': 'zh', 'ID': 'id', 'IN': 'hi', 'JP': 'ja', 'KG': 'ru',
    'KH': 'th', 'KR': 'ko', 'KZ': 'ru', 'LA': 'th', 'LK': 'ta', 'MM': 'th',
    'MN': 'ru', 'MO': 'zh', 'MV': 'hi', 'MY': 'ms', 'NP': 'hi', 'PH': 'tl',
    'PK': 'ur', 'SG': 'zh', 'TH': 'th', 'TJ': 'fa', 'TM': 'ru', 'TW': 'zh',
    'UZ': 'ru', 'VN': 'vi',

    // Americas
    'AR': 'es', 'BO': 'es', 'BR': 'pt', 'CA': 'en', 'CL': 'es', 'CO': 'es',
    'CR': 'es', 'CU': 'es', 'DO': 'es', 'EC': 'es', 'GT': 'es', 'HN': 'es',
    'HT': 'ht', 'MX': 'es', 'NI': 'es', 'PA': 'es', 'PE': 'es', 'PR': 'es',
    'PY': 'es', 'SV': 'es', 'US': 'en', 'UY': 'es', 'VE': 'es',

    // Oceania
    'AU': 'en', 'FJ': 'en', 'NC': 'fr', 'NZ': 'en', 'PF': 'fr', 'PG': 'en',
  };

  /// The language spoken in [countryCode], or null if there is no useful
  /// supported answer.
  ///
  /// [countryCode] is case-insensitive; anything that is not a two-letter code
  /// returns null rather than throwing, since it arrives from platform APIs.
  static Language? forCountry(String? countryCode) {
    if (countryCode == null || countryCode.trim().length != 2) return null;
    final String? code = _byCountry[countryCode.trim().toUpperCase()];
    return LanguageCatalog.byCode(code);
  }

  /// Whether any country maps to [languageCode]. Used only by tests, to keep
  /// the table honest against the catalogue.
  static bool isMapped(String languageCode) =>
      _byCountry.containsValue(languageCode);

  /// Every language code the table refers to, for the same reason.
  static Set<String> get mappedLanguageCodes => _byCountry.values.toSet();
}

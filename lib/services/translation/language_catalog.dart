import 'language.dart';

/// The languages ML Kit can translate entirely on the device.
///
/// This list mirrors `TranslateLanguage` from `google_mlkit_translation`. It is
/// built once and cached, since the picker rebuilds against it on every
/// keystroke while searching.
class LanguageCatalog {
  const LanguageCatalog._();

  static const List<Language> all = <Language>[
    Language(code: 'af', name: 'Afrikaans', nativeName: 'Afrikaans', preferredLocale: 'af-ZA'),
    Language(code: 'sq', name: 'Albanian', nativeName: 'Shqip', preferredLocale: 'sq-AL'),
    Language(code: 'ar', name: 'Arabic', nativeName: 'العربية', preferredLocale: 'ar-SA', isRtl: true),
    Language(code: 'be', name: 'Belarusian', nativeName: 'Беларуская', preferredLocale: 'be-BY'),
    Language(code: 'bn', name: 'Bengali', nativeName: 'বাংলা', preferredLocale: 'bn-BD'),
    Language(code: 'bg', name: 'Bulgarian', nativeName: 'Български', preferredLocale: 'bg-BG'),
    Language(code: 'ca', name: 'Catalan', nativeName: 'Català', preferredLocale: 'ca-ES'),
    Language(code: 'zh', name: 'Chinese', nativeName: '中文', preferredLocale: 'zh-CN'),
    Language(code: 'hr', name: 'Croatian', nativeName: 'Hrvatski', preferredLocale: 'hr-HR'),
    Language(code: 'cs', name: 'Czech', nativeName: 'Čeština', preferredLocale: 'cs-CZ'),
    Language(code: 'da', name: 'Danish', nativeName: 'Dansk', preferredLocale: 'da-DK'),
    Language(code: 'nl', name: 'Dutch', nativeName: 'Nederlands', preferredLocale: 'nl-NL'),
    Language(code: 'en', name: 'English', nativeName: 'English', preferredLocale: 'en-US'),
    Language(code: 'eo', name: 'Esperanto', nativeName: 'Esperanto', preferredLocale: 'eo'),
    Language(code: 'et', name: 'Estonian', nativeName: 'Eesti', preferredLocale: 'et-EE'),
    Language(code: 'fi', name: 'Finnish', nativeName: 'Suomi', preferredLocale: 'fi-FI'),
    Language(code: 'fr', name: 'French', nativeName: 'Français', preferredLocale: 'fr-FR'),
    Language(code: 'gl', name: 'Galician', nativeName: 'Galego', preferredLocale: 'gl-ES'),
    Language(code: 'ka', name: 'Georgian', nativeName: 'ქართული', preferredLocale: 'ka-GE'),
    Language(code: 'de', name: 'German', nativeName: 'Deutsch', preferredLocale: 'de-DE'),
    Language(code: 'el', name: 'Greek', nativeName: 'Ελληνικά', preferredLocale: 'el-GR'),
    Language(code: 'gu', name: 'Gujarati', nativeName: 'ગુજરાતી', preferredLocale: 'gu-IN'),
    Language(code: 'ht', name: 'Haitian Creole', nativeName: 'Kreyòl ayisyen', preferredLocale: 'ht-HT'),
    Language(code: 'he', name: 'Hebrew', nativeName: 'עברית', preferredLocale: 'he-IL', isRtl: true),
    Language(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी', preferredLocale: 'hi-IN'),
    Language(code: 'hu', name: 'Hungarian', nativeName: 'Magyar', preferredLocale: 'hu-HU'),
    Language(code: 'is', name: 'Icelandic', nativeName: 'Íslenska', preferredLocale: 'is-IS'),
    Language(code: 'id', name: 'Indonesian', nativeName: 'Bahasa Indonesia', preferredLocale: 'id-ID'),
    Language(code: 'ga', name: 'Irish', nativeName: 'Gaeilge', preferredLocale: 'ga-IE'),
    Language(code: 'it', name: 'Italian', nativeName: 'Italiano', preferredLocale: 'it-IT'),
    Language(code: 'ja', name: 'Japanese', nativeName: '日本語', preferredLocale: 'ja-JP'),
    Language(code: 'kn', name: 'Kannada', nativeName: 'ಕನ್ನಡ', preferredLocale: 'kn-IN'),
    Language(code: 'ko', name: 'Korean', nativeName: '한국어', preferredLocale: 'ko-KR'),
    Language(code: 'lv', name: 'Latvian', nativeName: 'Latviešu', preferredLocale: 'lv-LV'),
    Language(code: 'lt', name: 'Lithuanian', nativeName: 'Lietuvių', preferredLocale: 'lt-LT'),
    Language(code: 'mk', name: 'Macedonian', nativeName: 'Македонски', preferredLocale: 'mk-MK'),
    Language(code: 'ms', name: 'Malay', nativeName: 'Bahasa Melayu', preferredLocale: 'ms-MY'),
    Language(code: 'mt', name: 'Maltese', nativeName: 'Malti', preferredLocale: 'mt-MT'),
    Language(code: 'mr', name: 'Marathi', nativeName: 'मराठी', preferredLocale: 'mr-IN'),
    Language(code: 'no', name: 'Norwegian', nativeName: 'Norsk', preferredLocale: 'nb-NO'),
    Language(code: 'fa', name: 'Persian', nativeName: 'فارسی', preferredLocale: 'fa-IR', isRtl: true),
    Language(code: 'pl', name: 'Polish', nativeName: 'Polski', preferredLocale: 'pl-PL'),
    Language(code: 'pt', name: 'Portuguese', nativeName: 'Português', preferredLocale: 'pt-BR'),
    Language(code: 'ro', name: 'Romanian', nativeName: 'Română', preferredLocale: 'ro-RO'),
    Language(code: 'ru', name: 'Russian', nativeName: 'Русский', preferredLocale: 'ru-RU'),
    Language(code: 'sk', name: 'Slovak', nativeName: 'Slovenčina', preferredLocale: 'sk-SK'),
    Language(code: 'sl', name: 'Slovenian', nativeName: 'Slovenščina', preferredLocale: 'sl-SI'),
    Language(code: 'es', name: 'Spanish', nativeName: 'Español', preferredLocale: 'es-ES'),
    Language(code: 'sw', name: 'Swahili', nativeName: 'Kiswahili', preferredLocale: 'sw-KE'),
    Language(code: 'sv', name: 'Swedish', nativeName: 'Svenska', preferredLocale: 'sv-SE'),
    Language(code: 'tl', name: 'Tagalog', nativeName: 'Tagalog', preferredLocale: 'fil-PH'),
    Language(code: 'ta', name: 'Tamil', nativeName: 'தமிழ்', preferredLocale: 'ta-IN'),
    Language(code: 'te', name: 'Telugu', nativeName: 'తెలుగు', preferredLocale: 'te-IN'),
    Language(code: 'th', name: 'Thai', nativeName: 'ไทย', preferredLocale: 'th-TH'),
    Language(code: 'tr', name: 'Turkish', nativeName: 'Türkçe', preferredLocale: 'tr-TR'),
    Language(code: 'uk', name: 'Ukrainian', nativeName: 'Українська', preferredLocale: 'uk-UA'),
    Language(code: 'ur', name: 'Urdu', nativeName: 'اردو', preferredLocale: 'ur-PK', isRtl: true),
    Language(code: 'vi', name: 'Vietnamese', nativeName: 'Tiếng Việt', preferredLocale: 'vi-VN'),
    Language(code: 'cy', name: 'Welsh', nativeName: 'Cymraeg', preferredLocale: 'cy-GB'),
  ];

  /// Codes shown in the picker's "Popular" section, in the order listed.
  static const List<String> _popularCodes = <String>[
    'en', 'es', 'fr', 'de', 'it', 'pt', 'zh', 'ja', 'ko', 'ar', 'hi', 'ru',
  ];

  static final Map<String, Language> _byCode = <String, Language>{
    for (final Language language in all) language.code: language,
  };

  static final List<Language> popular = <Language>[
    for (final String code in _popularCodes)
      if (_byCode[code] != null) _byCode[code]!,
  ];

  /// Default source language, used on first launch.
  static Language get defaultSource => byCode('en')!;

  /// Default target language, used on first launch.
  static Language get defaultTarget => byCode('es')!;

  static bool isAutoDetect(Language language) =>
      language.code == kAutoDetectLanguage.code;

  /// Looks up a language, returning null for unknown or auto-detect codes.
  static Language? byCode(String? code) {
    if (code == null) return null;
    return _byCode[code];
  }

  /// Resolves a code that may be `auto`, falling back to [fallback].
  static Language resolve(String? code, Language fallback) {
    if (code == kAutoDetectLanguage.code) return kAutoDetectLanguage;
    return _byCode[code] ?? fallback;
  }

  /// Case- and accent-tolerant search across both names and the code.
  ///
  /// Matching the code is deliberate: it costs nothing and helps the minority
  /// of users who do think in codes, without ever showing codes in the UI.
  static List<Language> search(String query) {
    final String needle = _normalise(query);
    if (needle.isEmpty) return all;
    return all.where((Language language) {
      return _normalise(language.name).contains(needle) ||
          _normalise(language.nativeName).contains(needle) ||
          language.code == needle;
    }).toList(growable: false);
  }

  static String _normalise(String value) {
    const Map<String, String> folded = <String, String>{
      'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a', 'å': 'a',
      'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
      'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
      'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o',
      'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
      'ç': 'c', 'č': 'c', 'ñ': 'n', 'ș': 's', 'š': 's', 'ž': 'z', 'ț': 't',
    };
    final StringBuffer buffer = StringBuffer();
    for (final String char in value.toLowerCase().split('')) {
      buffer.write(folded[char] ?? char);
    }
    return buffer.toString().trim();
  }
}

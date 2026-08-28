import 'language.dart';

/// The writing system a language is typed in.
///
/// Only as fine-grained as the app needs: languages that are typed with the
/// same characters share an entry, because the point is to tell one keyboard's
/// output from another's, not to catalogue orthography.
enum LanguageScript {
  latin,
  cyrillic,
  arabic,
  devanagari,
  bengali,
  greek,
  gujarati,
  hebrew,
  han,
  japanese,
  kannada,
  korean,
  georgian,
  tamil,
  telugu,
  thai,
}

/// Which characters belong to which writing system.
///
/// Used to keep the input box to the language the user picked, so that
/// choosing Urdu and then typing English is caught at the keyboard rather than
/// producing a translation of the wrong thing.
///
/// Everything here is deliberately permissive about the shared furniture of
/// writing — digits, spaces, punctuation, currency, emoji — because none of it
/// belongs to a language, and a rule that rejects a full stop or an apostrophe
/// is a rule nobody can type through.
class LanguageScripts {
  const LanguageScripts._();

  /// The script [language] is written in, or null when there is no rule for it
  /// and anything the user types should be left alone.
  ///
  /// Auto-detect returns null by design: the whole point of it is that the
  /// user has not said what they are about to type.
  static LanguageScript? of(Language language) => _byCode[language.code];

  /// Whether [rune] can be typed in [script].
  static bool allows(LanguageScript script, int rune) =>
      _isNeutral(rune) || _within(_rangesFor(script), rune);

  /// [text] with everything [script] cannot be written in removed.
  static String filter(String text, LanguageScript script) {
    final StringBuffer kept = StringBuffer();
    for (final int rune in text.runes) {
      if (allows(script, rune)) kept.writeCharCode(rune);
    }
    return kept.toString();
  }

  /// A character class matching everything [script] accepts.
  ///
  /// Built once per script and cached: it is handed to a text input formatter,
  /// which runs on every keystroke.
  static RegExp patternFor(LanguageScript script) {
    return _patterns[script] ??= RegExp(
      '[${_classOf(_neutral)}${_classOf(_rangesFor(script))}]',
      unicode: true,
    );
  }

  static final Map<LanguageScript, RegExp> _patterns =
      <LanguageScript, RegExp>{};

  static bool _isNeutral(int rune) => _within(_neutral, rune);

  static bool _within(List<(int, int)> ranges, int rune) {
    for (final (int start, int end) in ranges) {
      if (rune >= start && rune <= end) return true;
    }
    return false;
  }

  static String _classOf(List<(int, int)> ranges) {
    final StringBuffer out = StringBuffer();
    for (final (int start, int end) in ranges) {
      out.write('\\u{${start.toRadixString(16)}}');
      out.write('-');
      out.write('\\u{${end.toRadixString(16)}}');
    }
    return out.toString();
  }

  /// Characters that belong to no language in particular.
  ///
  /// Digits, spaces, punctuation, maths, currency, arrows and emoji, plus the
  /// invisible marks that make right-to-left and Indic text work at all:
  /// U+200C and U+200D join and separate letters in Urdu, Persian and Hindi,
  /// and U+200E/U+200F set direction. Dropping those would break the very
  /// languages this feature exists for.
  static const List<(int, int)> _neutral = <(int, int)>[
    (0x0009, 0x000D), // tab, newlines
    (0x0020, 0x0040), // space, punctuation, ASCII digits, : ; < = > ? @
    (0x005B, 0x0060), // brackets, backslash, underscore, backtick
    (0x007B, 0x007E), // braces, pipe, tilde
    (0x00A0, 0x00BF), // non-breaking space, ¡ « » ° ± ¿ and friends
    (0x00D7, 0x00D7), // ×
    (0x00F7, 0x00F7), // ÷
    (0x2000, 0x206F), // general punctuation, ZWNJ/ZWJ, direction marks
    (0x20A0, 0x20BF), // currency
    (0x2100, 0x214F), // letterlike symbols, ™ №
    (0x2150, 0x218F), // number forms
    (0x2190, 0x22FF), // arrows and maths
    (0x2460, 0x24FF), // enclosed alphanumerics
    (0x25A0, 0x27BF), // geometric shapes, misc symbols, dingbats
    (0x2B00, 0x2BFF), // more arrows and shapes
    (0xFE00, 0xFE0F), // variation selectors
    (0xFEFF, 0xFEFF), // zero-width no-break space
    (0x1F000, 0x1FAFF), // emoji
  ];

  static List<(int, int)> _rangesFor(LanguageScript script) {
    switch (script) {
      case LanguageScript.latin:
        return _latin;
      case LanguageScript.cyrillic:
        return _cyrillic;
      case LanguageScript.arabic:
        return _arabic;
      case LanguageScript.devanagari:
        return _devanagari;
      case LanguageScript.bengali:
        return _bengali;
      case LanguageScript.greek:
        return _greek;
      case LanguageScript.gujarati:
        return _gujarati;
      case LanguageScript.hebrew:
        return _hebrew;
      case LanguageScript.han:
        return _han;
      case LanguageScript.japanese:
        return _japanese;
      case LanguageScript.kannada:
        return _kannada;
      case LanguageScript.korean:
        return _korean;
      case LanguageScript.georgian:
        return _georgian;
      case LanguageScript.tamil:
        return _tamil;
      case LanguageScript.telugu:
        return _telugu;
      case LanguageScript.thai:
        return _thai;
    }
  }

  /// Combining marks, which sit on top of a letter and are never typed alone.
  /// Included in every alphabetic script below that uses them.
  static const (int, int) _combining = (0x0300, 0x036F);

  static const List<(int, int)> _latin = <(int, int)>[
    (0x0041, 0x005A),
    (0x0061, 0x007A),
    (0x00C0, 0x00FF), // Latin-1 letters: à é ñ ö ü
    (0x0100, 0x017F), // Latin Extended-A: ā ć ę ł ş ž
    (0x0180, 0x024F), // Latin Extended-B: ƒ ǎ ș ț
    _combining,
    (0x1E00, 0x1EFF), // Latin Extended Additional: Vietnamese ế ộ ữ
    (0x2C60, 0x2C7F),
    (0xA720, 0xA7FF),
  ];

  static const List<(int, int)> _cyrillic = <(int, int)>[
    (0x0400, 0x04FF),
    (0x0500, 0x052F),
    _combining,
    (0x2DE0, 0x2DFF),
    (0xA640, 0xA69F),
  ];

  static const List<(int, int)> _arabic = <(int, int)>[
    (0x0600, 0x06FF), // Arabic, and the Urdu and Persian letters
    (0x0750, 0x077F), // Arabic Supplement
    (0x0870, 0x089F), // Arabic Extended-B
    (0x08A0, 0x08FF), // Arabic Extended-A
    (0xFB50, 0xFDFF), // presentation forms A
    (0xFE70, 0xFEFF), // presentation forms B
  ];

  static const List<(int, int)> _devanagari = <(int, int)>[
    (0x0900, 0x097F),
    (0xA8E0, 0xA8FF), // Devanagari Extended
  ];

  static const List<(int, int)> _bengali = <(int, int)>[(0x0980, 0x09FF)];

  static const List<(int, int)> _greek = <(int, int)>[
    (0x0370, 0x03FF),
    _combining,
    (0x1F00, 0x1FFF), // Greek Extended: the polytonic accents
  ];

  static const List<(int, int)> _gujarati = <(int, int)>[(0x0A80, 0x0AFF)];

  static const List<(int, int)> _hebrew = <(int, int)>[
    (0x0590, 0x05FF),
    (0xFB1D, 0xFB4F),
  ];

  /// Chinese, plus the punctuation and full-width forms that come with a CJK
  /// keyboard and are typed as part of ordinary sentences.
  static const List<(int, int)> _han = <(int, int)>[
    (0x2E80, 0x2EFF), // CJK radicals
    (0x3000, 0x303F), // CJK punctuation： 。 、 「 」
    (0x3200, 0x33FF),
    (0x3400, 0x4DBF), // extension A
    (0x4E00, 0x9FFF), // the main block
    (0xF900, 0xFAFF), // compatibility ideographs
    (0xFF00, 0xFFEF), // full-width forms
    (0x20000, 0x2EBEF), // extensions B onwards
  ];

  /// Japanese is written with three scripts at once, so all of them are here.
  static const List<(int, int)> _japanese = <(int, int)>[
    (0x2E80, 0x2EFF),
    (0x3000, 0x303F),
    (0x3040, 0x309F), // hiragana
    (0x30A0, 0x30FF), // katakana
    (0x31F0, 0x31FF), // katakana phonetic extensions
    (0x3200, 0x33FF),
    (0x3400, 0x4DBF),
    (0x4E00, 0x9FFF), // kanji
    (0xF900, 0xFAFF),
    (0xFF00, 0xFFEF), // full-width and half-width katakana
    (0x20000, 0x2EBEF),
  ];

  static const List<(int, int)> _kannada = <(int, int)>[(0x0C80, 0x0CFF)];

  static const List<(int, int)> _korean = <(int, int)>[
    (0x1100, 0x11FF), // jamo
    (0x3000, 0x303F),
    (0x3130, 0x318F), // compatibility jamo
    (0xA960, 0xA97F),
    (0xAC00, 0xD7AF), // hangul syllables
    (0xD7B0, 0xD7FF),
    (0xFF00, 0xFFEF),
  ];

  static const List<(int, int)> _georgian = <(int, int)>[
    (0x10A0, 0x10FF),
    (0x1C90, 0x1CBF), // Georgian Extended
    (0x2D00, 0x2D2F),
  ];

  static const List<(int, int)> _tamil = <(int, int)>[(0x0B80, 0x0BFF)];

  static const List<(int, int)> _telugu = <(int, int)>[(0x0C00, 0x0C7F)];

  static const List<(int, int)> _thai = <(int, int)>[(0x0E00, 0x0E7F)];

  /// Every language in the catalogue, by the script it is written in.
  ///
  /// A language missing here is one the app will not restrict, which is the
  /// safe way round: an unrestricted box translates fine, whereas a wrong rule
  /// stops somebody typing their own language.
  static const Map<String, LanguageScript> _byCode = <String, LanguageScript>{
    // Latin
    'af': LanguageScript.latin, 'sq': LanguageScript.latin,
    'ca': LanguageScript.latin, 'hr': LanguageScript.latin,
    'cs': LanguageScript.latin, 'da': LanguageScript.latin,
    'nl': LanguageScript.latin, 'en': LanguageScript.latin,
    'eo': LanguageScript.latin, 'et': LanguageScript.latin,
    'fi': LanguageScript.latin, 'fr': LanguageScript.latin,
    'gl': LanguageScript.latin, 'de': LanguageScript.latin,
    'ht': LanguageScript.latin, 'hu': LanguageScript.latin,
    'is': LanguageScript.latin, 'id': LanguageScript.latin,
    'ga': LanguageScript.latin, 'it': LanguageScript.latin,
    'lv': LanguageScript.latin, 'lt': LanguageScript.latin,
    'ms': LanguageScript.latin, 'mt': LanguageScript.latin,
    'no': LanguageScript.latin, 'pl': LanguageScript.latin,
    'pt': LanguageScript.latin, 'ro': LanguageScript.latin,
    'sk': LanguageScript.latin, 'sl': LanguageScript.latin,
    'es': LanguageScript.latin, 'sw': LanguageScript.latin,
    'sv': LanguageScript.latin, 'tl': LanguageScript.latin,
    'tr': LanguageScript.latin, 'vi': LanguageScript.latin,
    'cy': LanguageScript.latin,

    // Cyrillic
    'be': LanguageScript.cyrillic, 'bg': LanguageScript.cyrillic,
    'mk': LanguageScript.cyrillic, 'ru': LanguageScript.cyrillic,
    'uk': LanguageScript.cyrillic,

    // Arabic script
    'ar': LanguageScript.arabic, 'fa': LanguageScript.arabic,
    'ur': LanguageScript.arabic,

    // Everything else
    'bn': LanguageScript.bengali,
    'el': LanguageScript.greek,
    'gu': LanguageScript.gujarati,
    'he': LanguageScript.hebrew,
    'hi': LanguageScript.devanagari,
    'mr': LanguageScript.devanagari,
    'ja': LanguageScript.japanese,
    'ka': LanguageScript.georgian,
    'kn': LanguageScript.kannada,
    'ko': LanguageScript.korean,
    'ta': LanguageScript.tamil,
    'te': LanguageScript.telugu,
    'th': LanguageScript.thai,
    'zh': LanguageScript.han,
  };
}

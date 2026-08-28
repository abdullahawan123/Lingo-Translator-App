import 'package:flutter_test/flutter_test.dart';
import 'package:translation_app/services/translation/language.dart';
import 'package:translation_app/services/translation/language_catalog.dart';
import 'package:translation_app/services/translation/language_script.dart';

/// The input box refuses characters, which is the kind of rule that is
/// invisible when it works and infuriating when it is slightly wrong. These
/// pin down both halves: that the wrong language is kept out, and that nobody
/// is stopped from typing their own.
void main() {
  String keep(String code, String text) {
    final Language language = LanguageCatalog.byCode(code)!;
    return LanguageScripts.filter(text, LanguageScripts.of(language)!);
  }

  group('keeps the chosen language out of the wrong box', () {
    test('Urdu takes Urdu and not English', () {
      expect(keep('ur', 'میں ٹھیک ہوں'), 'میں ٹھیک ہوں');
      expect(keep('ur', 'hello میں'), ' میں');
    });

    test('English takes English and not Urdu', () {
      expect(keep('en', 'hello there'), 'hello there');
      expect(keep('en', 'hello میں'), 'hello ');
    });

    test('Russian and Greek do not accept each other', () {
      expect(keep('ru', 'Привет'), 'Привет');
      expect(keep('ru', 'Привет hello'), 'Привет ');
      expect(keep('el', 'Γειά σου'), 'Γειά σου');
      expect(keep('el', 'Γειά Привет'), 'Γειά ');
    });

    test('Chinese and Japanese take their own characters', () {
      expect(keep('zh', '你好世界'), '你好世界');
      // Japanese needs all three of its scripts at once.
      expect(keep('ja', 'こんにちは世界カタカナ'), 'こんにちは世界カタカナ');
      // Hiragana is not Chinese.
      expect(keep('zh', '你好こんにちは'), '你好');
    });
  });

  group('never blocks what the language actually needs', () {
    test('accents and Vietnamese tone marks survive', () {
      expect(keep('fr', 'Ça va très bien'), 'Ça va très bien');
      expect(keep('vi', 'Tôi khỏe, cảm ơn'), 'Tôi khỏe, cảm ơn');
      expect(keep('pl', 'Dziękuję bardzo'), 'Dziękuję bardzo');
      expect(keep('tr', 'İyiyim, teşekkürler'), 'İyiyim, teşekkürler');
    });

    test('the invisible joiners right-to-left text depends on survive', () {
      // U+200C and U+200D decide whether Urdu and Persian letters join up.
      // Dropping them silently rewrites the word.
      const String withJoiners = 'کتاب‌خانه‍';
      expect(keep('ur', withJoiners), withJoiners);
      expect(keep('fa', withJoiners), withJoiners);
      // As do the direction marks.
      expect(keep('he', 'שלום‏'), 'שלום‏');
    });

    test('digits, punctuation and emoji belong to no language', () {
      const String shared = '123 45.6 (7) — "8" 90% \$5 😀';
      for (final String code in <String>['en', 'ur', 'zh', 'ru', 'hi', 'ja']) {
        expect(keep(code, shared), shared, reason: 'in $code');
      }
    });

    test('newlines and spacing are left alone', () {
      expect(keep('en', 'one\ntwo\tthree'), 'one\ntwo\tthree');
    });
  });

  group('the catalogue and the rules agree', () {
    test('every language the app translates has a script', () {
      final List<String> missing = <String>[
        for (final Language language in LanguageCatalog.all)
          if (LanguageScripts.of(language) == null) language.code,
      ];
      expect(missing, isEmpty, reason: 'no script rule for: $missing');
    });

    test('every language can type its own name', () {
      // The best available sample of real text in each language, and the one
      // case where being wrong is guaranteed to be noticed.
      for (final Language language in LanguageCatalog.all) {
        expect(
          keep(language.code, language.nativeName),
          language.nativeName,
          reason: '${language.name} cannot type "${language.nativeName}"',
        );
      }
    });

    test('auto-detect restricts nothing', () {
      expect(LanguageScripts.of(kAutoDetectLanguage), isNull);
    });
  });

  test('the compiled pattern agrees with the range check', () {
    // patternFor() is what actually runs on every keystroke; allows() is what
    // the tests above read. They are built from the same ranges and must not
    // drift apart.
    for (final LanguageScript script in LanguageScript.values) {
      final RegExp pattern = LanguageScripts.patternFor(script);
      const String sample =
          'aA1 .,؟میں Привет 你好 こんにちは שלום हिन्दी 😀‌';
      final String viaPattern = pattern
          .allMatches(sample)
          .map((RegExpMatch m) => m[0])
          .join();
      expect(
        viaPattern,
        LanguageScripts.filter(sample, script),
        reason: 'disagreement for $script',
      );
    }
  });
}

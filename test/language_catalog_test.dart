import 'package:flutter_test/flutter_test.dart';
import 'package:translation_app/services/translation/language.dart';
import 'package:translation_app/services/translation/language_catalog.dart';

void main() {
  group('LanguageCatalog', () {
    test('covers every language ML Kit supports on device', () {
      expect(LanguageCatalog.all, hasLength(59));
    });

    test('has no duplicate codes', () {
      final Set<String> codes = LanguageCatalog.all
          .map((Language l) => l.code)
          .toSet();
      expect(codes, hasLength(LanguageCatalog.all.length));
    });

    test('every language has a name, native name and locale', () {
      for (final Language language in LanguageCatalog.all) {
        expect(language.name, isNotEmpty, reason: language.code);
        expect(language.nativeName, isNotEmpty, reason: language.code);
        expect(language.preferredLocale, isNotEmpty, reason: language.code);
      }
    });

    test('popular languages all exist in the catalogue', () {
      for (final Language language in LanguageCatalog.popular) {
        expect(LanguageCatalog.byCode(language.code), isNotNull);
      }
    });

    group('search', () {
      test('returns everything for an empty query', () {
        expect(LanguageCatalog.search('  '), hasLength(59));
      });

      test('matches the English name regardless of case', () {
        final List<Language> results = LanguageCatalog.search('SPAN');
        expect(results.map((Language l) => l.code), contains('es'));
      });

      test('matches the native name', () {
        final List<Language> results = LanguageCatalog.search('日本語');
        expect(results.single.code, 'ja');
      });

      test('ignores accents so "francais" finds Français', () {
        final List<Language> results = LanguageCatalog.search('francais');
        expect(results.map((Language l) => l.code), contains('fr'));
      });

      test('returns nothing for a query that matches no language', () {
        expect(LanguageCatalog.search('klingon'), isEmpty);
      });
    });

    group('resolve', () {
      test('keeps the auto-detect sentinel', () {
        final Language resolved = LanguageCatalog.resolve(
          'auto',
          LanguageCatalog.defaultSource,
        );
        expect(LanguageCatalog.isAutoDetect(resolved), isTrue);
      });

      test('falls back when the code is unknown', () {
        final Language resolved = LanguageCatalog.resolve(
          'not-a-language',
          LanguageCatalog.defaultTarget,
        );
        expect(resolved.code, LanguageCatalog.defaultTarget.code);
      });

      test('falls back when the code is null', () {
        final Language resolved = LanguageCatalog.resolve(
          null,
          LanguageCatalog.defaultSource,
        );
        expect(resolved.code, 'en');
      });
    });

    test('right-to-left languages are flagged', () {
      for (final String code in <String>['ar', 'he', 'fa', 'ur']) {
        expect(LanguageCatalog.byCode(code)!.isRtl, isTrue, reason: code);
      }
      expect(LanguageCatalog.byCode('en')!.isRtl, isFalse);
    });
  });
}

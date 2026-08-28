import 'package:flutter_test/flutter_test.dart';
import 'package:translation_app/services/location/country_languages.dart';
import 'package:translation_app/services/translation/language.dart';
import 'package:translation_app/services/translation/language_catalog.dart';

void main() {
  group('CountryLanguages', () {
    test('maps a country to the language spoken there', () {
      expect(CountryLanguages.forCountry('FR')?.code, 'fr');
      expect(CountryLanguages.forCountry('JP')?.code, 'ja');
      expect(CountryLanguages.forCountry('BR')?.code, 'pt');
    });

    test('accepts lower case and surrounding whitespace', () {
      // The code arrives from platform APIs, whose casing is not guaranteed.
      expect(CountryLanguages.forCountry('de')?.code, 'de');
      expect(CountryLanguages.forCountry(' es ')?.code, 'es');
    });

    test('returns null for anything that is not a country code', () {
      expect(CountryLanguages.forCountry(null), isNull);
      expect(CountryLanguages.forCountry(''), isNull);
      expect(CountryLanguages.forCountry('FRA'), isNull);
      expect(CountryLanguages.forCountry('ZZ'), isNull);
    });

    test('every mapped language exists in the catalogue', () {
      // A typo here would silently disable the feature for a whole country, so
      // the table is checked against the catalogue rather than trusted.
      for (final String code in CountryLanguages.mappedLanguageCodes) {
        expect(
          LanguageCatalog.byCode(code),
          isNotNull,
          reason: '"$code" is mapped from a country but is not translatable',
        );
      }
    });

    test('never maps a country to the auto-detect sentinel', () {
      expect(
        CountryLanguages.mappedLanguageCodes,
        isNot(contains(kAutoDetectLanguage.code)),
      );
    });

    test('covers the countries travellers most often fly into', () {
      const List<String> common = <String>[
        'US', 'GB', 'FR', 'ES', 'IT', 'DE', 'JP', 'CN', 'TH', 'AE',
        'TR', 'MX', 'IN', 'ID', 'PT', 'GR', 'NL', 'VN', 'EG', 'PK',
      ];
      for (final String country in common) {
        expect(
          CountryLanguages.forCountry(country),
          isNotNull,
          reason: 'no local language mapped for $country',
        );
      }
    });
  });
}

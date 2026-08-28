import 'package:flutter_test/flutter_test.dart';
import 'package:translation_app/features/phrasebook/data/phrase_catalog.dart';
import 'package:translation_app/features/phrasebook/domain/phrase.dart';

void main() {
  group('PhraseCatalog', () {
    test('phrase ids are unique', () {
      // Favourites are stored by id, so a duplicate would make one phrase
      // silently star another.
      final Set<String> ids = PhraseCatalog.phrases
          .map((Phrase p) => p.id)
          .toSet();
      expect(ids, hasLength(PhraseCatalog.phrases.length));
    });

    test('every phrase belongs to a real category', () {
      for (final Phrase phrase in PhraseCatalog.phrases) {
        expect(
          PhraseCatalog.categoryById(phrase.categoryId),
          isNotNull,
          reason: phrase.id,
        );
      }
    });

    test('every category has phrases', () {
      for (final PhraseCategory category in PhraseCatalog.categories) {
        expect(
          PhraseCatalog.forCategory(category.id),
          isNotEmpty,
          reason: category.id,
        );
      }
    });

    test('no phrase text is empty or a placeholder', () {
      for (final Phrase phrase in PhraseCatalog.phrases) {
        expect(phrase.text.trim(), isNotEmpty, reason: phrase.id);
        expect(
          phrase.text.toLowerCase(),
          isNot(anyOf(contains('lorem'), contains('todo'), contains('sample'))),
          reason: phrase.id,
        );
      }
    });

    test('natural variants differ from the direct wording', () {
      for (final Phrase phrase in PhraseCatalog.phrases) {
        if (phrase.hasNaturalVariant) {
          expect(phrase.naturalText, isNot(phrase.text), reason: phrase.id);
        }
      }
    });

    test('emergency phrases are short enough to read at a glance', () {
      for (final Phrase phrase in PhraseCatalog.forCategory('emergency')) {
        expect(phrase.text.length, lessThanOrEqualTo(45), reason: phrase.id);
      }
    });

    test('featured categories are real categories', () {
      for (final PhraseCategory category in PhraseCatalog.featured) {
        expect(PhraseCatalog.categoryById(category.id), isNotNull);
      }
    });

    group('search', () {
      test('is empty for a blank query', () {
        expect(PhraseCatalog.search('   '), isEmpty);
      });

      test('finds phrases by a word in the middle', () {
        final List<Phrase> results = PhraseCatalog.search('ambulance');
        expect(results, isNotEmpty);
        expect(results.first.categoryId, 'emergency');
      });

      test('searches the natural variant too', () {
        final List<Phrase> results = PhraseCatalog.search('book a room');
        expect(results.map((Phrase p) => p.id), contains('ht_book_room'));
      });
    });

    test('byId finds a known phrase and misses an unknown one', () {
      expect(PhraseCatalog.byId('em_help'), isNotNull);
      expect(PhraseCatalog.byId('does_not_exist'), isNull);
    });
  });
}

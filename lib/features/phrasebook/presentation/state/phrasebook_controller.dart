import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/service_providers.dart';
import '../../data/phrase_catalog.dart';
import '../../domain/phrase.dart';

/// The set of phrases the user has saved, as phrase ids.
class PhraseFavoritesController extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() {
    return ref.read(phraseFavoritesRepositoryProvider).favoriteIds();
  }

  Future<void> toggle(String phraseId) async {
    final Set<String> current = state.valueOrNull ?? <String>{};
    final bool nextValue = !current.contains(phraseId);

    final Set<String> optimistic = <String>{...current};
    if (nextValue) {
      optimistic.add(phraseId);
    } else {
      optimistic.remove(phraseId);
    }
    state = AsyncValue<Set<String>>.data(optimistic);

    try {
      await ref
          .read(phraseFavoritesRepositoryProvider)
          .setFavorite(phraseId, nextValue);
    } catch (error, stackTrace) {
      // Put the old set back so the star matches what is actually stored.
      state = AsyncValue<Set<String>>.data(current);
      state = AsyncValue<Set<String>>.error(error, stackTrace);
    }
  }

  Future<void> clear() async {
    state = const AsyncValue<Set<String>>.data(<String>{});
    await ref.read(phraseFavoritesRepositoryProvider).clear();
  }
}

final AsyncNotifierProvider<PhraseFavoritesController, Set<String>>
phraseFavoritesProvider =
    AsyncNotifierProvider<PhraseFavoritesController, Set<String>>(
      PhraseFavoritesController.new,
    );

/// The saved phrases themselves, resolved from the catalogue.
final Provider<List<Phrase>> savedPhrasesProvider = Provider<List<Phrase>>((
  Ref ref,
) {
  final Set<String> ids =
      ref.watch(phraseFavoritesProvider).valueOrNull ?? const <String>{};
  return <Phrase>[
    for (final String id in ids)
      if (PhraseCatalog.byId(id) != null) PhraseCatalog.byId(id)!,
  ];
});

/// Current text in the phrasebook search field.
final StateProvider<String> phraseSearchQueryProvider = StateProvider<String>(
  (Ref ref) => '',
);

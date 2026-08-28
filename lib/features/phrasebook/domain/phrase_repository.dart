/// Tracks which ready-made phrases the user has saved.
///
/// Only ids are stored: the phrase wording itself lives in the app, so saved
/// phrases stay correct if the wording is ever improved.
abstract class PhraseFavoritesRepository {
  Future<Set<String>> favoriteIds();

  Future<void> setFavorite(String phraseId, bool isFavorite);

  Future<void> clear();
}

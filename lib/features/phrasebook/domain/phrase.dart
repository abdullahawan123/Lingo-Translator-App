import 'package:flutter/foundation.dart';

/// A ready-made phrase the user can translate without typing.
@immutable
class Phrase {
  const Phrase({
    required this.id,
    required this.categoryId,
    required this.text,
    this.naturalText,
  });

  /// Stable identifier, used as the favourites key. Never reuse an id for
  /// different wording or saved favourites will point at the wrong phrase.
  final String id;

  final String categoryId;

  /// The direct, plainly-worded version.
  final String text;

  /// A softer, more idiomatic way to say the same thing.
  ///
  /// Both variants are written by hand, not generated — the UI never claims
  /// otherwise. Null when the direct wording is already the natural one.
  final String? naturalText;

  bool get hasNaturalVariant => naturalText != null;
}

/// A situation the user might be in, e.g. "Restaurant".
@immutable
class PhraseCategory {
  const PhraseCategory({
    required this.id,
    required this.name,
    required this.emoji,
    required this.description,
  });

  final String id;
  final String name;

  /// Shown large on the situation cards; paired with [name] so the meaning
  /// never depends on the emoji alone.
  final String emoji;

  final String description;
}

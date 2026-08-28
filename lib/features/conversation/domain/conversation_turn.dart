import 'package:flutter/foundation.dart';

import '../../../services/translation/language.dart';

/// Who spoke.
enum Speaker {
  /// The person holding the phone.
  you,

  /// The person they are talking to.
  them,
}

/// One thing that was said, with its translation.
@immutable
class ConversationTurn {
  const ConversationTurn({
    required this.id,
    required this.speaker,
    required this.spokenText,
    required this.translatedText,
    required this.spokenLanguage,
    required this.translatedLanguage,
  });

  final int id;
  final Speaker speaker;

  /// What was actually said, in the speaker's own language.
  final String spokenText;

  /// What the other person needs to read or hear.
  final String translatedText;

  final Language spokenLanguage;
  final Language translatedLanguage;
}

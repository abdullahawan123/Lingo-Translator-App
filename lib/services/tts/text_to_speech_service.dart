import 'package:flutter/foundation.dart';

import '../translation/language.dart';

/// Which of the device's voices to speak with.
///
/// This is a preference, never a guarantee: which voices exist is entirely up
/// to the device and the languages installed on it, and plenty of languages
/// ship with exactly one. A request that cannot be honoured quietly falls back
/// to the device's own choice rather than refusing to speak.
enum VoiceGender {
  /// Whatever the device would pick on its own. Always available.
  device,

  /// A woman's voice, where the device has one for the language.
  female,

  /// A man's voice, where the device has one for the language.
  male,
}

/// What the device can actually offer for one language.
///
/// The distinction that matters is between "this language has only one voice"
/// and "this device never says which of its voices are men's and which are
/// women's". They look identical from [available] alone, and telling the user
/// the first when the truth is the second is a lie about their phone.
@immutable
class VoiceOptions {
  const VoiceOptions({
    required this.available,
    required this.isLabelled,
    required this.voiceCount,
  });

  /// Nothing is known yet — the platform call has not come back.
  static const VoiceOptions unknown = VoiceOptions(
    available: <VoiceGender>{VoiceGender.device},
    isLabelled: true,
    voiceCount: 0,
  );

  /// The voices that can actually be honoured. Always contains
  /// [VoiceGender.device].
  final Set<VoiceGender> available;

  /// Whether the platform labelled the gender of any voice for this language.
  ///
  /// False on essentially every Android device: the engines report voice names
  /// like `en-us-x-tpf-local` and no gender at all, so a request for a woman's
  /// voice cannot be honoured however many voices are installed. iOS 17 and
  /// newer do report it.
  final bool isLabelled;

  /// How many voices the device has for the language, labelled or not.
  final int voiceCount;

  /// Whether asking for [gender] would change anything.
  bool canHonour(VoiceGender gender) =>
      gender == VoiceGender.device || available.contains(gender);
}

/// Speaks text aloud using the device's built-in voices.
abstract class TextToSpeechService {
  /// Emits true while speech is playing, false when it stops or finishes.
  Stream<bool> get isSpeaking;

  /// Whether the device has a voice installed for [language].
  Future<bool> isLanguageSupported(Language language);

  /// Speaks [text] in [language]. A second call interrupts the first.
  ///
  /// Throws an `AppFailure` when no voice is available for the language.
  Future<void> speak(String text, Language language);

  Future<void> stop();

  /// Sets the speaking rate, where 0.0 is slowest and 1.0 is fastest.
  Future<void> setRate(double rate);

  /// Chooses which voice to speak with from now on.
  Future<void> setVoiceGender(VoiceGender gender);

  /// What the device can actually provide for [language].
  ///
  /// The settings screen uses this to say when a choice will have no effect,
  /// instead of offering a switch that silently does nothing.
  Future<VoiceOptions> availableVoices(Language language);

  Future<void> dispose();
}

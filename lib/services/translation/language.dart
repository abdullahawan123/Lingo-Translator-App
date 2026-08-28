import 'package:flutter/widgets.dart';

/// A language the app can translate to or from.
///
/// [code] is a BCP-47 primary subtag (`en`, `es`, `zh`). Codes are an
/// implementation detail: the UI shows [name] and [nativeName] only.
@immutable
class Language {
  const Language({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.preferredLocale,
    this.isRtl = false,
  });

  /// BCP-47 primary subtag, matching ML Kit's `TranslateLanguage.bcpCode`.
  final String code;

  /// English name, e.g. "Spanish".
  final String name;

  /// The language's own name, e.g. "Español".
  final String nativeName;

  /// A full locale used when asking the device to speak or listen, e.g.
  /// `es-ES`. Bare subtags often fail to match an installed voice.
  final String preferredLocale;

  /// Whether text in this language reads right-to-left.
  final bool isRtl;

  TextDirection get textDirection =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;

  /// The character shown in the language avatar.
  String get initial => nativeName.characters.first;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Language && other.code == code);

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'Language($code)';
}

/// Sentinel used when the user wants the app to work out the language itself.
///
/// It is not a real ML Kit language — [LanguageCatalog.isAutoDetect] identifies
/// it and the translation service resolves it before translating.
const Language kAutoDetectLanguage = Language(
  code: 'auto',
  name: 'Detect language',
  nativeName: 'Detect language',
  preferredLocale: 'en-US',
);

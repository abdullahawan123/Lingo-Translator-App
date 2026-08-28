import 'package:flutter/services.dart';

import '../../services/translation/language_script.dart';

/// Keeps a text field to one writing system.
///
/// Typing or pasting anything the chosen language cannot be written in is
/// dropped, and [onRejected] fires so the screen can explain why the character
/// never appeared. Without that the field simply ignores the user, which reads
/// as a broken keyboard rather than a rule.
class ScriptInputFormatter extends TextInputFormatter {
  ScriptInputFormatter({required LanguageScript script, this.onRejected})
    : _allowed = FilteringTextInputFormatter.allow(
        LanguageScripts.patternFor(script),
      );

  /// Delegated to rather than reimplemented: getting the cursor and the
  /// composing region right while characters disappear from the middle of a
  /// string is fiddly, and this is the framework's own answer to it.
  final FilteringTextInputFormatter _allowed;

  final void Function()? onRejected;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final TextEditingValue filtered = _allowed.formatEditUpdate(
      oldValue,
      newValue,
    );
    if (filtered.text != newValue.text) onRejected?.call();
    return filtered;
  }
}

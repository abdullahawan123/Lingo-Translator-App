import 'package:flutter/foundation.dart';

import '../translation/language.dart';

/// Text found in a photo.
@immutable
class OcrResult {
  const OcrResult({required this.fullText, required this.blocks});

  /// Everything that was found, in reading order.
  final String fullText;

  /// Individual paragraphs, so the user can translate one part of a sign or
  /// menu instead of the whole image.
  final List<String> blocks;

  bool get isEmpty => fullText.trim().isEmpty;

  static const OcrResult empty = OcrResult(fullText: '', blocks: <String>[]);
}

/// Reads text out of an image.
abstract class OcrService {
  /// Recognises text in the image at [imagePath].
  ///
  /// [expectedLanguage] selects the right script model — Latin, Chinese,
  /// Japanese, Korean or Devanagari — which materially improves accuracy.
  ///
  /// Throws an `AppFailure` if the image can't be read.
  Future<OcrResult> recognizeText(String imagePath, {Language? expectedLanguage});

  Future<void> dispose();
}

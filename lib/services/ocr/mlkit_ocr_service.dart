import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../core/errors/error_mapper.dart';
import '../translation/language.dart';
import 'ocr_service.dart';

/// On-device text recognition backed by ML Kit.
class MlKitOcrService implements OcrService {
  /// One recogniser per script, created on demand. Each holds a native object,
  /// so they are reused rather than rebuilt per photo.
  final Map<TextRecognitionScript, TextRecognizer> _recognizers =
      <TextRecognitionScript, TextRecognizer>{};

  @override
  Future<OcrResult> recognizeText(
    String imagePath, {
    Language? expectedLanguage,
  }) async {
    try {
      final TextRecognizer recognizer = _recognizerFor(
        _scriptFor(expectedLanguage),
      );
      final RecognizedText recognised = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );

      final List<String> blocks = recognised.blocks
          .map((TextBlock block) => block.text.trim())
          .where((String text) => text.isNotEmpty)
          .toList(growable: false);

      return OcrResult(fullText: recognised.text.trim(), blocks: blocks);
    } catch (error) {
      throw ErrorMapper.map(
        error,
        fallback: "I couldn't read that image. Try taking the photo again.",
      );
    }
  }

  /// Picks the script model matching the language being photographed.
  ///
  /// Latin covers the large majority of languages, so it is the fallback.
  TextRecognitionScript _scriptFor(Language? language) {
    switch (language?.code) {
      case 'zh':
        return TextRecognitionScript.chinese;
      case 'ja':
        return TextRecognitionScript.japanese;
      case 'ko':
        return TextRecognitionScript.korean;
      case 'hi':
      case 'mr':
        return TextRecognitionScript.devanagiri;
      default:
        return TextRecognitionScript.latin;
    }
  }

  TextRecognizer _recognizerFor(TextRecognitionScript script) {
    return _recognizers.putIfAbsent(
      script,
      () => TextRecognizer(script: script),
    );
  }

  @override
  Future<void> dispose() async {
    for (final TextRecognizer recognizer in _recognizers.values) {
      await recognizer.close();
    }
    _recognizers.clear();
  }
}

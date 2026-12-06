/// @file ocr_service.dart
/// خدمة OCR — تطبيق Terzy.
/// واجهة التعرف الضوئي على النصوص من الصور (حالياً بديلة).
library;

/// نتيجة التعرف الضوئي: النص المستخرج من الصورة.
class OcrResult {
  final String recognizedText;
  OcrResult(this.recognizedText);
  bool get isEmpty => recognizedText.trim().isEmpty;
}

/// واجهة OCR بديلة حالياً تُرجع نصاً فارغاً (الاعتماد على Gemini).
class OcrService {
  Future<OcrResult> recognizeImage(String imagePath) async {
    return OcrResult('');
  }

  void dispose() {}
}

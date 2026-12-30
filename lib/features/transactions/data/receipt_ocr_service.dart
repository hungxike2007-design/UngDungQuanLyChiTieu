import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:quanlychitieu_app/features/transactions/domain/receipt_text_parser.dart';

/// Dịch vụ quét hóa đơn On-Device OCR bằng Google ML Kit (miễn phí, chạy offline trên Android/iOS).
class ReceiptOcrService {
  ReceiptOcrService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<ReceiptParseResult?> pickAndScan(ImageSource source) async {
    if (!isSupportedPlatform) {
      throw UnsupportedError(
        'Quét hóa đơn OCR chỉ hỗ trợ trên điện thoại Android và iOS.',
      );
    }

    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;

    final inputImage = InputImage.fromFilePath(file.path);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      return ReceiptTextParser.parse(recognized.text);
    } finally {
      await recognizer.close();
    }
  }
}

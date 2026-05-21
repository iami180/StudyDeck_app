import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  OcrService() : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  Future<String> recognizeFromFile(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognized = await _recognizer.processImage(inputImage);
    return recognized.text;
  }

  Future<String> recognizeFromFileIfExists(String? path) async {
    if (path == null || path.isEmpty) return '';
    final file = File(path);
    if (!await file.exists()) return '';
    return recognizeFromFile(path);
  }

  void dispose() => _recognizer.close();
}

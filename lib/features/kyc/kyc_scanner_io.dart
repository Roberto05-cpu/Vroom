import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

import 'scan_result.dart';

bool get _mobile => Platform.isAndroid || Platform.isIOS;

Future<File> _tmp(Uint8List b) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/kyc_${DateTime.now().microsecondsSinceEpoch}.jpg');
  await f.writeAsBytes(b);
  return f;
}

/// OCR + détection de visage (photo de la CNI / du permis), 100 % on-device.
Future<ScanResult> scanDocument(Uint8List bytes) async {
  if (!_mobile) return const ScanResult();
  final f = await _tmp(bytes);
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final detector = FaceDetector(options: FaceDetectorOptions());
  try {
    final input = InputImage.fromFilePath(f.path);
    final text = await recognizer.processImage(input);
    final faces = await detector.processImage(input);
    return ScanResult(supported: true, text: text.text, faces: faces.length);
  } catch (_) {
    return const ScanResult();
  } finally {
    await recognizer.close();
    await detector.close();
    try {
      await f.delete();
    } catch (_) {}
  }
}

/// Détection de visage sur le selfie.
Future<ScanResult> scanSelfie(Uint8List bytes) async {
  if (!_mobile) return const ScanResult();
  final f = await _tmp(bytes);
  final detector = FaceDetector(options: FaceDetectorOptions());
  try {
    final faces = await detector.processImage(InputImage.fromFilePath(f.path));
    return ScanResult(supported: true, faces: faces.length);
  } catch (_) {
    return const ScanResult();
  } finally {
    await detector.close();
    try {
      await f.delete();
    } catch (_) {}
  }
}

import 'dart:io';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceDetectorService {
  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableLandmarks: false,
      enableContours: false,
    ),
  );

  Future<List<Face>> detectFacesFromFile(String path) async {
    final input = InputImage.fromFile(File(path));
    return _detector.processImage(input);
  }

  Future<void> dispose() => _detector.close();
}

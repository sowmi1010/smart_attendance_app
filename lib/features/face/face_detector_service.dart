import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceDetectorService {
  /* =========================================================
      SINGLETON (reuse detector → faster)
     ========================================================= */

  static final FaceDetectorService _instance = FaceDetectorService._internal();

  factory FaceDetectorService() => _instance;

  FaceDetectorService._internal();

  /* =========================================================
      FAST MODE (best for attendance)
     ========================================================= */

  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.fast, // 🔥 much faster
      enableLandmarks: false,
      enableContours: false,
      enableClassification: false,
      enableTracking: true, // better grouping
      minFaceSize: 0.05, // detect small faces
    ),
  );

  /* =========================================================
      DETECT FROM FILE
     ========================================================= */

  Future<List<Face>> detectFacesFromFile(String path, {int? maxFaces}) async {
    if (kIsWeb) return const [];

    try {
      final input = InputImage.fromFilePath(path);

      final faces = await _detector.processImage(input);

      if (maxFaces != null && faces.length > maxFaces) {
        return faces.take(maxFaces).toList(growable: false);
      }

      return faces;
    } catch (_) {
      return const [];
    }
  }

  /* =========================================================
      DETECT FROM BYTES (future ready)
     ========================================================= */

  Future<List<Face>> detectFacesFromBytes(
    Uint8List bytes, {
    required InputImageMetadata metadata,
    int? maxFaces,
  }) async {
    if (kIsWeb) return const [];

    try {
      final input = InputImage.fromBytes(bytes: bytes, metadata: metadata);

      final faces = await _detector.processImage(input);

      if (maxFaces != null && faces.length > maxFaces) {
        return faces.take(maxFaces).toList(growable: false);
      }

      return faces;
    } catch (_) {
      return const [];
    }
  }

  /* ========================================================= */

  Future<void> dispose() async {
    await _detector.close();
  }
}

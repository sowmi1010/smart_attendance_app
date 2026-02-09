import 'dart:typed_data';
import '../face/face_matcher.dart';

class FaceRecognizerService {
  /* =========================================================
      CONFIG
     ========================================================= */

  /// Slightly bigger vector = better separation
  static const int _embeddingSize = 192;

  /* =========================================================
      PLACEHOLDER EMBEDDING (FAST + STABLE)
      Until real TFLite model is added
     ========================================================= */

  Future<List<double>?> getEmbedding(Uint8List faceJpegBytes) async {
    if (faceJpegBytes.isEmpty) return null;

    final vec = List<double>.filled(_embeddingSize, 0);

    // 🔥 Faster + better mixing than modulo hashing
    int hash = 0;

    for (int i = 0; i < faceJpegBytes.length; i++) {
      final b = faceJpegBytes[i];

      // rolling hash mix
      hash = (hash * 31 + b) & 0x7fffffff;

      final idx = hash % _embeddingSize;

      vec[idx] += (b / 255.0);
    }

    // small smoothing (spreads info)
    for (int i = 1; i < vec.length; i++) {
      vec[i] += vec[i - 1] * 0.15;
    }

    // normalize once (important for cosine similarity)
    return FaceMatcher.normalize(vec);
  }
}

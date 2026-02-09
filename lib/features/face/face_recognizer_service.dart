import 'dart:typed_data';

class FaceRecognizerService {
  // Later you will load mobilefacenet.tflite and return embedding.
  // For now this returns null so app still runs.
  Future<List<double>?> getEmbedding(Uint8List faceJpegBytes) async {
    return null;
  }
}

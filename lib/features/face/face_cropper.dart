import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceCropper {
  /// Returns JPEG bytes for the biggest face.
  static Uint8List? cropBiggestFaceJpeg(
    Uint8List fullImageBytes,
    List<Face> faces,
  ) {
    if (faces.isEmpty) return null;

    final decoded = img.decodeImage(fullImageBytes);
    if (decoded == null) return null;

    Face biggest = faces.first;
    double maxArea = 0;

    for (final f in faces) {
      final r = f.boundingBox;
      final area = r.width * r.height;
      if (area > maxArea) {
        maxArea = area;
        biggest = f;
      }
    }

    final r = biggest.boundingBox;

    int x = r.left.round().clamp(0, decoded.width - 1);
    int y = r.top.round().clamp(0, decoded.height - 1);
    int w = r.width.round().clamp(1, decoded.width - x);
    int h = r.height.round().clamp(1, decoded.height - y);

    // add padding
    final pad = (0.15 * w).round();
    x = (x - pad).clamp(0, decoded.width - 1);
    y = (y - pad).clamp(0, decoded.height - 1);
    w = (w + 2 * pad).clamp(1, decoded.width - x);
    h = (h + 2 * pad).clamp(1, decoded.height - y);

    final cropped = img.copyCrop(decoded, x: x, y: y, width: w, height: h);
    final resized = img.copyResizeCropSquare(
      cropped,
      size: 160,
    ); // model-ready later
    final jpeg = img.encodeJpg(resized, quality: 90);
    return Uint8List.fromList(jpeg);
  }
}

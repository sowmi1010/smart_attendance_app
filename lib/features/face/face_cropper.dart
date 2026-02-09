import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../../core/constants.dart';

class FaceCropper {
  /* =========================================================
      SETTINGS
     ========================================================= */

  static const int _modelSize = 160;
  static const int _jpegQuality = 95;
  static const double _paddingRatio = 0.18;

  /* =========================================================
      BIGGEST FACE (REGISTRATION)
     ========================================================= */

  static Uint8List? cropBiggestFaceJpeg(
    Uint8List fullImageBytes,
    List<Face> faces,
  ) {
    if (faces.isEmpty) return null;

    final decoded = img.decodeImage(fullImageBytes);
    if (decoded == null) return null;

    faces.sort(
      (a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(
        a.boundingBox.width * a.boundingBox.height,
      ),
    );

    return _cropFace(decoded, faces.first);
  }

  /* =========================================================
      MULTIPLE FACES (GROUP ATTENDANCE)
     ========================================================= */

  static List<Uint8List> cropFacesJpeg(
    Uint8List fullImageBytes,
    List<Face> faces,
  ) {
    if (faces.isEmpty) return const [];

    final decoded = img.decodeImage(fullImageBytes);
    if (decoded == null) return const [];

    /// Biggest faces first = better recognition
    faces.sort(
      (a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(
        a.boundingBox.width * a.boundingBox.height,
      ),
    );

    final maxFaces = AppConstants.maxFacesToProcess;

    final result = <Uint8List>[];

    for (final face in faces) {
      if (result.length >= maxFaces) break;

      final bytes = _cropFace(decoded, face);
      if (bytes != null) result.add(bytes);
    }

    return result;
  }

  /* =========================================================
      WEB FALLBACK GRID
     ========================================================= */

  static List<Uint8List> buildWebGridFaceCrops(
    Uint8List fullImageBytes, {
    required int targetCount,
  }) {
    if (targetCount <= 0) return const [];

    final decoded = img.decodeImage(fullImageBytes);
    if (decoded == null) return const [];

    final grid = _squareCeil(targetCount);
    final cellW = decoded.width ~/ grid;
    final cellH = decoded.height ~/ grid;

    final result = <Uint8List>[];

    for (int r = 0; r < grid; r++) {
      for (int c = 0; c < grid; c++) {
        if (result.length >= targetCount) break;

        final tile = img.copyCrop(
          decoded,
          x: c * cellW,
          y: r * cellH,
          width: cellW,
          height: cellH,
        );

        result.add(_encode(tile));
      }
    }

    return result;
  }

  /* =========================================================
      CENTER CROP (FALLBACK)
     ========================================================= */

  static Uint8List? cropCenterFaceJpeg(Uint8List fullImageBytes) {
    final decoded = img.decodeImage(fullImageBytes);
    if (decoded == null) return null;

    final minEdge = decoded.width < decoded.height
        ? decoded.width
        : decoded.height;

    final cropped = img.copyCrop(
      decoded,
      x: (decoded.width - minEdge) ~/ 2,
      y: (decoded.height - minEdge) ~/ 2,
      width: minEdge,
      height: minEdge,
    );

    return _encode(cropped);
  }

  /* =========================================================
      CORE CROP LOGIC
     ========================================================= */

  static Uint8List? _cropFace(img.Image decoded, Face face) {
    final r = face.boundingBox;

    int x = r.left.round();
    int y = r.top.round();
    int w = r.width.round();
    int h = r.height.round();

    final padX = (w * _paddingRatio).round();
    final padY = (h * _paddingRatio).round();

    x -= padX;
    y -= padY;
    w += padX * 2;
    h += padY * 2;

    x = x.clamp(0, decoded.width - 1);
    y = y.clamp(0, decoded.height - 1);
    w = w.clamp(1, decoded.width - x);
    h = h.clamp(1, decoded.height - y);

    if (w <= 0 || h <= 0) return null;

    final cropped = img.copyCrop(decoded, x: x, y: y, width: w, height: h);

    return _encode(cropped);
  }

  static Uint8List _encode(img.Image image) {
    final resized = img.copyResizeCropSquare(
      image,
      size: _modelSize,
      interpolation: img.Interpolation.cubic,
    );

    return Uint8List.fromList(img.encodeJpg(resized, quality: _jpegQuality));
  }

  /* ========================================================= */

  static int _squareCeil(int value) {
    int n = 1;
    while (n * n < value) {
      n++;
    }
    return n;
  }
}

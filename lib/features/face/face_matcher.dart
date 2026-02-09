import 'dart:math';

class FaceMatcher {
  /* =========================================================
      COSINE SIMILARITY (FAST VERSION)
     ========================================================= */

  /// Optimized cosine similarity
  /// Assumes vectors are already normalized for max speed
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0;

    double dot = 0;

    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
    }

    return dot; // because normalized → dot = cosine
  }

  /* =========================================================
      NORMALIZE ONCE (VERY IMPORTANT)
     ========================================================= */

  static List<double> normalize(List<double> v) {
    double sum = 0;

    for (final x in v) {
      sum += x * x;
    }

    final mag = sqrt(sum);

    if (mag == 0) return v;

    return v.map((e) => e / mag).toList(growable: false);
  }

  /* =========================================================
      SAFE FULL VERSION (no normalization required)
     ========================================================= */

  static double cosineSimilaritySafe(List<double> a, List<double> b) {
    if (a.length != b.length) return 0;

    double dot = 0, na = 0, nb = 0;

    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      na += a[i] * a[i];
      nb += b[i] * b[i];
    }

    final denom = sqrt(na) * sqrt(nb);

    return denom == 0 ? 0 : dot / denom;
  }

  /* =========================================================
      EUCLIDEAN DISTANCE (optional future)
     ========================================================= */

  static double euclideanDistance(List<double> a, List<double> b) {
    if (a.length != b.length) return double.infinity;

    double sum = 0;

    for (int i = 0; i < a.length; i++) {
      final d = a[i] - b[i];
      sum += d * d;
    }

    return sqrt(sum);
  }
}

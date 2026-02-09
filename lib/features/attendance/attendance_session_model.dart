import 'dart:convert';
import '../../core/constants.dart';

class AttendanceSessionLog {
  final int? id;

  final String date;
  final String time;

  final int expectedGroupSize;
  final int detectedFaces;
  final int presentCount;
  final int absentCount;
  final int matchedFaces;

  final String mode;

  final String? imagePath;

  final List<String> recognizedNames;

  const AttendanceSessionLog({
    this.id,
    required this.date,
    required this.time,
    required this.expectedGroupSize,
    required this.detectedFaces,
    required this.presentCount,
    required this.absentCount,
    required this.matchedFaces,
    required this.mode,
    this.imagePath,
    this.recognizedNames = const [],
  });

  /* =========================================================
      HELPERS (UI + DASHBOARD READY)
     ========================================================= */

  int get total => presentCount + absentCount;

  double get attendanceRate => total == 0 ? 0 : (presentCount * 100.0 / total);

  bool get isGoodSession => attendanceRate >= 75;

  String get summaryText => "$presentCount / $total Present";

  String get prettyTime {
    final parts = time.split(':');
    if (parts.length < 2) return time;

    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts[1];

    final suffix = hour >= 12 ? "PM" : "AM";
    final h = hour > 12
        ? hour - 12
        : hour == 0
        ? 12
        : hour;

    return "$h:$minute $suffix";
  }

  /* =========================================================
      COPY
     ========================================================= */

  AttendanceSessionLog copyWith({
    int? id,
    String? date,
    String? time,
    int? expectedGroupSize,
    int? detectedFaces,
    int? presentCount,
    int? absentCount,
    int? matchedFaces,
    String? mode,
    String? imagePath,
    List<String>? recognizedNames,
  }) {
    return AttendanceSessionLog(
      id: id ?? this.id,
      date: date ?? this.date,
      time: time ?? this.time,
      expectedGroupSize: expectedGroupSize ?? this.expectedGroupSize,
      detectedFaces: detectedFaces ?? this.detectedFaces,
      presentCount: presentCount ?? this.presentCount,
      absentCount: absentCount ?? this.absentCount,
      matchedFaces: matchedFaces ?? this.matchedFaces,
      mode: mode ?? this.mode,
      imagePath: imagePath ?? this.imagePath,
      recognizedNames: recognizedNames ?? this.recognizedNames,
    );
  }

  /* =========================================================
      MAP
     ========================================================= */

  Map<String, Object?> toMap() => {
    'id': id,
    'date': date,
    'time': time,
    'expectedGroupSize': expectedGroupSize,
    'detectedFaces': detectedFaces,
    'presentCount': presentCount,
    'absentCount': absentCount,
    'matchedFaces': matchedFaces,
    'mode': mode,
    'imagePath': imagePath,
    'recognizedNames': jsonEncode(recognizedNames),
  };

  static AttendanceSessionLog fromMap(Map<String, Object?> row) {
    final decoded = row['recognizedNames'];

    return AttendanceSessionLog(
      id: row['id'] as int?,
      date: row['date']?.toString() ?? '',
      time: row['time']?.toString() ?? '',
      expectedGroupSize: _toInt(row['expectedGroupSize']),
      detectedFaces: _toInt(row['detectedFaces']),
      presentCount: _toInt(row['presentCount']),
      absentCount: _toInt(row['absentCount']),
      matchedFaces: _toInt(row['matchedFaces']),
      mode: row['mode']?.toString() ?? AppConstants.modeGroupPhoto,
      imagePath: row['imagePath']?.toString(),
      recognizedNames: decoded is String
          ? _decodeNames(decoded)
          : const <String>[],
    );
  }

  /* =========================================================
      PRIVATE HELPERS
     ========================================================= */

  static int _toInt(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  static List<String> _decodeNames(String raw) {
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return list.whereType<String>().toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}

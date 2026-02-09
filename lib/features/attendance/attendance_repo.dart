import 'dart:convert';

import '../../core/constants.dart';
import '../../core/db/app_db.dart';
import '../students/student_repo.dart';
import 'attendance_session_model.dart';

class AttendanceRepo {
  final StudentRepo _studentRepo = StudentRepo();

  static String dateFrom(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-'
        '${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')}';
  }

  static String timeFrom(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}:'
        '${dt.second.toString().padLeft(2, '0')}';
  }

  Future<Map<String, int>> markGroupAttendanceWithSummary({
    required Set<int> presentStudentIds,
    required int expectedGroupSize,
    required int detectedFaces,
    required int matchedFaces,
    required List<String> recognizedNames,
    String? forDate,
    String mode = AppConstants.modeGroupPhoto,
    String? imagePath,
  }) async {
    final db = await AppDb.instance;
    final students = await _studentRepo.getAll();
    if (students.isEmpty) {
      return {'present': 0, 'absent': 0, 'total': 0};
    }

    final now = DateTime.now();
    final date = forDate ?? dateFrom(now);
    final time = timeFrom(now);

    int present = 0;
    int absent = 0;

    await db.transaction((txn) async {
      final sessionId = await txn.insert('attendance_sessions', {
        'date': date,
        'time': time,
        'expectedGroupSize': expectedGroupSize,
        'detectedFaces': detectedFaces,
        'matchedFaces': matchedFaces,
        'presentCount': 0,
        'absentCount': 0,
        'mode': mode,
        'imagePath': imagePath,
        'recognizedNames': jsonEncode(recognizedNames),
      });

      final batch = txn.batch();
      for (final student in students) {
        final id = student.id;
        if (id == null) continue;
        final isPresent = presentStudentIds.contains(id);
        if (isPresent) {
          present++;
        } else {
          absent++;
        }

        batch.insert('attendance_log', {
          'sessionId': sessionId,
          'studentId': id,
          'status': isPresent ? AppConstants.present : AppConstants.absent,
          'confidence': null,
          'createdAt': DateTime.now().toIso8601String(),
        });
      }
      await batch.commit(noResult: true);

      await txn.update(
        'attendance_sessions',
        {'presentCount': present, 'absentCount': absent},
        where: 'id = ?',
        whereArgs: [sessionId],
      );
    });

    return {'present': present, 'absent': absent, 'total': present + absent};
  }

  Future<Map<String, int>> getSummaryByDate(String date) async {
    final db = await AppDb.instance;
    final rows = await db.rawQuery(
      '''
      SELECT presentCount, absentCount
      FROM attendance_sessions
      WHERE date = ?
      ORDER BY id DESC
      LIMIT 1
    ''',
      [date],
    );

    if (rows.isEmpty) {
      return {'present': 0, 'absent': 0, 'total': 0};
    }

    final row = rows.first;
    final present = row['presentCount'] as int? ?? 0;
    final absent = row['absentCount'] as int? ?? 0;
    return {'present': present, 'absent': absent, 'total': present + absent};
  }

  Future<List<Map<String, Object?>>> getByDate(
    String date, {
    String statusFilter = 'All',
    String query = '',
  }) async {
    final db = await AppDb.instance;
    final where = <String>[];
    final args = <Object?>[date];

    if (statusFilter != 'All') {
      where.add('l.status = ?');
      args.add(statusFilter);
    }

    final q = query.trim();
    if (q.isNotEmpty) {
      where.add('(st.rollNo LIKE ? OR st.name LIKE ?)');
      args.add('%$q%');
      args.add('%$q%');
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';

    return db.rawQuery(
      '''
      WITH latest_session AS (
        SELECT id
        FROM attendance_sessions s2
        WHERE s2.date = ?
        ORDER BY s2.id DESC
        LIMIT 1
      )
      SELECT
        l.id,
        s.date,
        s.time,
        l.status,
        st.rollNo,
        st.name
      FROM attendance_log l
      JOIN attendance_sessions s ON s.id = l.sessionId
      JOIN students st ON st.id = l.studentId
      JOIN latest_session ls ON ls.id = s.id
      $whereClause
      ORDER BY st.rollNo COLLATE NOCASE ASC
    ''',
      args,
    );
  }

  Future<List<AttendanceSessionLog>> getRecentSessionLogs({
    int limit = AppConstants.maxRecentLogs,
    String? forDate,
  }) async {
    final db = await AppDb.instance;
    final rows = forDate == null
        ? await db.query(
            'attendance_sessions',
            orderBy: 'id DESC',
            limit: limit,
          )
        : await db.query(
            'attendance_sessions',
            where: 'date = ?',
            whereArgs: [forDate],
            orderBy: 'id DESC',
            limit: limit,
          );

    return rows.map(AttendanceSessionLog.fromMap).toList(growable: false);
  }

  Future<Map<String, num>> getDashboardMetrics(String date) async {
    final students = await _studentRepo.getAll();
    final summary = await getSummaryByDate(date);
    final total = students.length;
    final present = summary['present'] ?? 0;
    final absent = summary['absent'] ?? 0;
    final rate = total == 0 ? 0 : (present * 100.0 / total);
    return {
      'totalStudents': total,
      'present': present,
      'absent': absent,
      'attendanceRate': rate,
    };
  }

  Future<List<Map<String, Object?>>> getRecentDateSummaries({
    int days = 7,
  }) async {
    final db = await AppDb.instance;
    return db.rawQuery(
      '''
      WITH latest_per_date AS (
        SELECT s.*
        FROM attendance_sessions s
        JOIN (
          SELECT date, MAX(id) AS maxId
          FROM attendance_sessions
          GROUP BY date
        ) x ON x.maxId = s.id
      )
      SELECT
        date,
        presentCount AS present,
        absentCount AS absent
      FROM latest_per_date
      ORDER BY date DESC
      LIMIT ?
    ''',
      [days],
    );
  }

  Future<void> clearAllAttendanceData() async {
    final db = await AppDb.instance;
    await db.transaction((txn) async {
      await txn.delete('attendance_log');
      await txn.delete('attendance_sessions');
    });
  }
}

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../constants.dart';

class AppDb {
  static const _dbVersion = 5;
  static Database? _db;

  static Future<Database> get instance async {
    if (_db != null) return _db!;

    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, 'smart_attendance.db');

    _db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, v) async {
        await _createStudentsTable(db);
        await _createAttendanceSessionTable(db);
        await _createAttendanceLogTable(db);
        await _createIndexes(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await _createStudentsTable(db);
        await _createAttendanceSessionTable(db);
        await _createAttendanceLogTable(db);
        await _createIndexes(db);

        if (oldVersion < 5) {
          await _migrateLegacyAttendanceIfNeeded(db);
        }
      },
    );
    return _db!;
  }

  static Future<void> _createStudentsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS students(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        rollNo TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        embedding TEXT,
        createdAt TEXT NOT NULL
      );
    ''');
  }

  static Future<void> _createAttendanceSessionTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS attendance_sessions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        expectedGroupSize INTEGER NOT NULL,
        detectedFaces INTEGER NOT NULL,
        matchedFaces INTEGER NOT NULL,
        presentCount INTEGER NOT NULL,
        absentCount INTEGER NOT NULL,
        mode TEXT NOT NULL,
        imagePath TEXT,
        recognizedNames TEXT
      );
    ''');
  }

  static Future<void> _createAttendanceLogTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS attendance_log(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sessionId INTEGER NOT NULL,
        studentId INTEGER NOT NULL,
        status TEXT NOT NULL,
        confidence REAL,
        createdAt TEXT,
        FOREIGN KEY(sessionId) REFERENCES attendance_sessions(id),
        FOREIGN KEY(studentId) REFERENCES students(id)
      );
    ''');
  }

  static Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_session_date ON attendance_sessions(date);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_session_date_time ON attendance_sessions(date, time);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_log_session ON attendance_log(sessionId);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_log_student ON attendance_log(studentId);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_students_roll ON students(rollNo);',
    );
  }

  static Future<bool> _tableExists(Database db, String name) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name = ?",
      [name],
    );
    return rows.isNotEmpty;
  }

  static Future<void> _migrateLegacyAttendanceIfNeeded(Database db) async {
    final hasLegacy = await _tableExists(db, 'attendance');
    if (!hasLegacy) return;

    final hasSessionData = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM attendance_sessions',
    );
    final existing = hasSessionData.first['c'] as int? ?? 0;
    if (existing > 0) return;

    final dates = await db.rawQuery(
      'SELECT DISTINCT date FROM attendance ORDER BY date ASC',
    );

    for (final row in dates) {
      final date = row['date'] as String?;
      if (date == null || date.isEmpty) continue;

      final latestRows = await db.rawQuery(
        '''
        WITH latest AS (
          SELECT a.*
          FROM attendance a
          JOIN (
            SELECT studentId, date, MAX(id) AS maxId
            FROM attendance
            WHERE date = ?
            GROUP BY studentId, date
          ) x ON x.maxId = a.id
        )
        SELECT studentId, status, time
        FROM latest
        ORDER BY studentId ASC
      ''',
        [date],
      );

      if (latestRows.isEmpty) continue;

      int present = 0;
      int absent = 0;
      for (final rec in latestRows) {
        final status = rec['status'] as String? ?? '';
        if (status == AppConstants.present) {
          present++;
        } else {
          absent++;
        }
      }

      final time = latestRows.first['time'] as String? ?? '00:00:00';
      final sessionId = await db.insert('attendance_sessions', {
        'date': date,
        'time': time,
        'expectedGroupSize': latestRows.length,
        'detectedFaces': latestRows.length,
        'matchedFaces': present,
        'presentCount': present,
        'absentCount': absent,
        'mode': AppConstants.modeGroupPhoto,
        'imagePath': null,
        'recognizedNames': '[]',
      });

      final batch = db.batch();
      for (final rec in latestRows) {
        batch.insert('attendance_log', {
          'sessionId': sessionId,
          'studentId': rec['studentId'] as int,
          'status': rec['status'] as String? ?? AppConstants.absent,
          'confidence': null,
          'createdAt': DateTime.now().toIso8601String(),
        });
      }
      await batch.commit(noResult: true);
    }
  }
}

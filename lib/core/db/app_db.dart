import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class AppDb {
  static Database? _db;

  static Future<Database> get instance async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, 'smart_attendance.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, v) async {
        await db.execute('''
          CREATE TABLE students(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            rollNo TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            embedding TEXT, -- JSON string (vector) for recognition later
            createdAt TEXT NOT NULL
          );
        ''');

        await db.execute('''
          CREATE TABLE attendance(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            studentId INTEGER NOT NULL,
            date TEXT NOT NULL,
            time TEXT NOT NULL,
            status TEXT NOT NULL,
            FOREIGN KEY(studentId) REFERENCES students(id)
          );
        ''');

        await db.execute('''
          CREATE INDEX idx_attendance_date ON attendance(date);
        ''');
      },
    );
    return _db!;
  }
}

import '../../core/db/app_db.dart';
import 'attendance_model.dart';

class AttendanceRepo {
  Future<int> markPresent(int studentId) async {
    final db = await AppDb.instance;
    final now = DateTime.now();
    final date =
        "${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final time =
        "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";
    return db.insert('attendance', {
      'studentId': studentId,
      'date': date,
      'time': time,
      'status': 'Present',
    });
  }

  Future<List<Map<String, Object?>>> getByDate(String date) async {
    final db = await AppDb.instance;
    return db.rawQuery(
      '''
      SELECT a.id, a.date, a.time, a.status, s.rollNo, s.name
      FROM attendance a
      JOIN students s ON s.id = a.studentId
      WHERE a.date = ?
      ORDER BY a.time DESC
    ''',
      [date],
    );
  }
}

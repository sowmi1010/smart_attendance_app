import '../../core/db/app_db.dart';
import 'student_model.dart';

class StudentRepo {
  Future<int> addStudent(Student s) async {
    final db = await AppDb.instance;
    return db.insert('students', s.toMap());
  }

  Future<List<Student>> getAll() async {
    final db = await AppDb.instance;
    final rows = await db.query('students', orderBy: 'id DESC');
    return rows.map(Student.fromMap).toList();
  }

  Future<void> deleteStudent(int id) async {
    final db = await AppDb.instance;
    await db.delete('students', where: 'id = ?', whereArgs: [id]);
  }
}

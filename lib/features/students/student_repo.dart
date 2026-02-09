import '../../core/db/app_db.dart';
import 'student_model.dart';

class StudentRepo {
  /* =========================================================
      CACHE (🔥 huge performance boost)
     ========================================================= */

  List<Student>? _cache;

  /* ========================================================= */

  Future<int> addStudent(Student s) async {
    final db = await AppDb.instance;

    final id = await db.insert('students', s.toMap());

    // update cache instantly
    if (_cache != null) {
      _cache!.add(s.copyWith(id: id));
    }

    return id;
  }

  /* =========================================================
      LOAD ALL (cached)
     ========================================================= */

  Future<List<Student>> getAll({bool force = false}) async {
    if (!force && _cache != null) return _cache!;

    final db = await AppDb.instance;

    final rows = await db.query(
      'students',
      orderBy: 'rollNo COLLATE NOCASE ASC, id DESC',
    );

    _cache = rows.map(Student.fromMap).toList(growable: true);

    return _cache!;
  }

  /* =========================================================
      LOCAL SEARCH (FAST)
     ========================================================= */

  Future<List<Student>> search(String query) async {
    final all = await getAll();

    final q = query.trim().toLowerCase();

    if (q.isEmpty) return all;

    return all
        .where((s) {
          return s.rollNo.toLowerCase().contains(q) ||
              s.name.toLowerCase().contains(q);
        })
        .toList(growable: false);
  }

  /* =========================================================
      COUNT
     ========================================================= */

  Future<int> getCount() async {
    final all = await getAll();
    return all.length;
  }

  /* =========================================================
      FACE READY COUNT (🔥 useful for dashboard)
     ========================================================= */

  Future<int> getFaceReadyCount() async {
    final all = await getAll();
    return all.where((s) => s.hasFace).length;
  }

  /* =========================================================
      EXISTS CHECK (duplicate prevention)
     ========================================================= */

  Future<bool> existsRoll(String rollNo) async {
    final all = await getAll();

    final r = rollNo.trim().toLowerCase();

    return all.any((s) => s.rollNo.toLowerCase() == r);
  }

  /* =========================================================
      DELETE
     ========================================================= */

  Future<void> deleteStudent(int id) async {
    final db = await AppDb.instance;

    await db.delete('students', where: 'id = ?', whereArgs: [id]);

    // update cache
    _cache?.removeWhere((e) => e.id == id);
  }

  /* =========================================================
      BULK INSERT (future)
     ========================================================= */

  Future<void> bulkInsert(List<Student> students) async {
    final db = await AppDb.instance;

    await db.transaction((txn) async {
      for (final s in students) {
        await txn.insert('students', s.toMap());
      }
    });

    _cache = null; // force reload
  }

  /* =========================================================
      MANUAL REFRESH
     ========================================================= */

  Future<void> refresh() async {
    _cache = null;
    await getAll(force: true);
  }
}

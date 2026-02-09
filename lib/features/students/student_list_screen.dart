import 'package:flutter/material.dart';
import 'add_student_screen.dart';
import 'student_repo.dart';
import 'student_model.dart';

class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  final repo = StudentRepo();

  Future<List<Student>> _load() => repo.getAll();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Students")),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddStudentScreen()),
          );
          setState(() {});
        },
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Student>>(
        future: _load(),
        builder: (context, snap) {
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator());
          final students = snap.data!;
          if (students.isEmpty) {
            return const Center(child: Text("No students yet. Tap + to add."));
          }
          return ListView.separated(
            itemCount: students.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final s = students[i];
              return ListTile(
                title: Text("${s.rollNo} • ${s.name}"),
                subtitle: Text(
                  s.embeddingJson == null
                      ? "No face embedding (register face)"
                      : "Face registered",
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await repo.deleteStudent(s.id!);
                    setState(() {});
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

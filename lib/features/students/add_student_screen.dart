import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../attendance/mark_attendance_screen.dart';
import '../face/face_detector_service.dart';
import '../face/face_cropper.dart';
import 'student_repo.dart';
import 'student_model.dart';

class AddStudentScreen extends StatefulWidget {
  const AddStudentScreen({super.key});

  @override
  State<AddStudentScreen> createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends State<AddStudentScreen> {
  final rollCtrl = TextEditingController();
  final nameCtrl = TextEditingController();
  final repo = StudentRepo();

  bool saving = false;
  String? info;

  @override
  void dispose() {
    rollCtrl.dispose();
    nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _registerFaceAndSave() async {
    setState(() {
      saving = true;
      info = null;
    });

    final camStatus = await Permission.camera.request();
    if (!camStatus.isGranted) {
      setState(() {
        saving = false;
        info = "Camera permission required.";
      });
      return;
    }

    // Open camera screen in "register mode" and get cropped face bytes
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MarkAttendanceScreen(registerMode: true),
      ),
    );

    if (result == null || result is! Map) {
      setState(() {
        saving = false;
        info = "Cancelled.";
      });
      return;
    }

    final faceJpegBytes = result['faceJpegBytes'] as List<int>?;
    if (faceJpegBytes == null) {
      setState(() {
        saving = false;
        info = "No face detected. Try again.";
      });
      return;
    }

    // TODO: Later replace this with real embedding from TFLite model
    // For now we store a dummy embedding computed from image bytes (still local)
    final dummyEmbedding = _dummyEmbedding(faceJpegBytes);

    final s = Student(
      rollNo: rollCtrl.text.trim(),
      name: nameCtrl.text.trim(),
      createdAt: DateTime.now().toIso8601String(),
      embeddingJson: jsonEncode(dummyEmbedding),
    );

    try {
      await repo.addStudent(s);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        saving = false;
        info = "Error: ${e.toString()}";
      });
    }
  }

  List<double> _dummyEmbedding(List<int> bytes) {
    // Simple deterministic vector from bytes (placeholder only)
    final vec = List<double>.filled(128, 0);
    for (int i = 0; i < bytes.length; i++) {
      vec[i % 128] += (bytes[i] % 17) / 17.0;
    }
    final norm = (vec.fold<double>(0, (a, b) => a + (b * b))).sqrtSafe();
    return vec.map((v) => v / (norm == 0 ? 1 : norm)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final canSave =
        rollCtrl.text.trim().isNotEmpty && nameCtrl.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text("Add Student")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: rollCtrl,
              decoration: const InputDecoration(labelText: "Roll No"),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: "Name"),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (!canSave || saving) ? null : _registerFaceAndSave,
                icon: const Icon(Icons.face),
                label: Text(saving ? "Saving..." : "Register Face & Save"),
              ),
            ),
            if (info != null) ...[
              const SizedBox(height: 12),
              Text(info!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 24),
            const Text(
              "Note: Recognition model will be added later.\nNow it stores a placeholder embedding offline.",
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

extension _SqrtExt on double {
  double sqrtSafe() => this <= 0 ? 0 : (this).toDouble().sqrt();
}

// Quick sqrt without importing dart:math everywhere
extension _DoubleMath on double {
  double sqrt() {
    double x = this;
    double z = x / 2.0;
    double y = 0.0;
    while ((z - y).abs() > 0.000001) {
      y = z;
      z = (x / z + z) / 2.0;
    }
    return z;
  }
}

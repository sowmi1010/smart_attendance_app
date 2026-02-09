import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:smart_attendance/features/attendance/mark_attendance_screen.dart';
import 'package:smart_attendance/features/face/face_matcher.dart';
import 'package:smart_attendance/features/face/face_recognizer_service.dart';

import 'student_model.dart';
import 'student_repo.dart';

class AddStudentScreen extends StatefulWidget {
  const AddStudentScreen({super.key});

  @override
  State<AddStudentScreen> createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends State<AddStudentScreen> {
  final TextEditingController rollCtrl = TextEditingController();
  final TextEditingController nameCtrl = TextEditingController();

  final StudentRepo repo = StudentRepo();
  final FaceRecognizerService recognizer = FaceRecognizerService();

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  bool saving = false;
  String? info;

  @override
  void dispose() {
    rollCtrl.dispose();
    nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _registerFaceAndSave() async {
    final valid = formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final rollNo = rollCtrl.text.trim();
    final name = nameCtrl.text.trim();

    setState(() {
      saving = true;
      info = null;
    });

    try {
      if (!kIsWeb) {
        final camStatus = await Permission.camera.request();
        if (!camStatus.isGranted) {
          if (!mounted) return;
          setState(() {
            saving = false;
            info = 'Camera permission required.';
          });
          return;
        }
      }

      if (!mounted) return;

      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const MarkAttendanceScreen(registerMode: true),
        ),
      );

      if (!mounted) return;

      if (result == null || result is! Map) {
        setState(() {
          saving = false;
          info = 'Face capture cancelled.';
        });
        return;
      }

      final bytes = result['faceJpegBytes'];
      if (bytes is! List<int>) {
        setState(() {
          saving = false;
          info = 'No face detected. Try again.';
        });
        return;
      }

      final embedding = await recognizer.getEmbedding(Uint8List.fromList(bytes));
      if (embedding == null) {
        setState(() {
          saving = false;
          info = 'Failed to generate face embedding.';
        });
        return;
      }

      final normalized = FaceMatcher.normalize(embedding);

      final student = Student(
        rollNo: rollNo,
        name: name,
        createdAt: DateTime.now().toIso8601String(),
        embeddingJson: jsonEncode(normalized),
      );

      await repo.addStudent(student);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${student.name} saved successfully.')),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => info = '$e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canSave = rollCtrl.text.trim().isNotEmpty && nameCtrl.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Add Student')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    scheme.primaryContainer.withValues(alpha: 0.9),
                    scheme.tertiaryContainer.withValues(alpha: 0.86),
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                        child: Icon(Icons.badge_outlined, color: scheme.primary),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Register New Profile',
                        style: TextStyle(
                          color: scheme.onPrimaryContainer,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Enter student details, then capture a clear face image for recognition. You can switch between front and back camera.',
                    style: TextStyle(
                      color: scheme.onPrimaryContainer.withValues(alpha: 0.86),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextFormField(
                      controller: rollCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Student ID',
                        prefixIcon: Icon(Icons.tag),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return 'Student ID is required';
                        if (text.length < 2) return 'Student ID is too short';
                        return null;
                      },
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Student Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      textInputAction: TextInputAction.done,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return 'Student name is required';
                        if (text.length < 2) return 'Enter a valid name';
                        return null;
                      },
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: (!canSave || saving) ? null : _registerFaceAndSave,
              icon: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.camera_alt_outlined),
              label: Text(saving ? 'Saving...' : 'Capture Face and Save'),
            ),
            if (info != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: scheme.onErrorContainer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        info!,
                        style: TextStyle(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'dart:io';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../face/face_detector_service.dart';
import '../face/face_cropper.dart';
import '../students/student_repo.dart';
import 'attendance_repo.dart';

class MarkAttendanceScreen extends StatefulWidget {
  final bool registerMode;
  const MarkAttendanceScreen({super.key, this.registerMode = false});

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  CameraController? _cam;
  bool _busy = false;
  String? _status;
  List<Face> _faces = [];
  XFile? _lastPhoto;

  final faceService = FaceDetectorService();
  final studentRepo = StudentRepo();
  final attendanceRepo = AttendanceRepo();

  @override
  void initState() {
    super.initState();
    _initCam();
  }

  Future<void> _initCam() async {
    final camPerm = await Permission.camera.request();
    if (!camPerm.isGranted) {
      setState(() => _status = "Camera permission denied.");
      return;
    }

    final cameras = await availableCameras();
    final back = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    final ctrl = CameraController(
      back,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    await ctrl.initialize();

    if (!mounted) return;
    setState(() => _cam = ctrl);
  }

  @override
  void dispose() {
    _cam?.dispose();
    faceService.dispose();
    super.dispose();
  }

  Future<void> _captureAndDetect() async {
    if (_cam == null || _busy) return;
    setState(() {
      _busy = true;
      _status = null;
      _faces = [];
    });

    try {
      final photo = await _cam!.takePicture();
      _lastPhoto = photo;

      final faces = await faceService.detectFacesFromFile(photo.path);
      setState(() {
        _faces = faces;
        _status = faces.isEmpty
            ? "No face found. Try again."
            : "Faces detected: ${faces.length}";
      });

      // If registerMode: crop biggest face and return it
      if (widget.registerMode) {
        if (faces.isEmpty) {
          setState(() => _busy = false);
          return;
        }
        final bytes = await File(photo.path).readAsBytes();
        final faceJpeg = FaceCropper.cropBiggestFaceJpeg(bytes, faces);
        if (!mounted) return;
        Navigator.pop(context, {
          'photoPath': photo.path,
          'faceJpegBytes': faceJpeg,
        });
        return;
      }

      // Attendance mode: for now just mark first student as present if any faces
      // (Recognition matching will be added later)
      if (faces.isNotEmpty) {
        final students = await studentRepo.getAll();
        if (students.isEmpty) {
          setState(
            () => _status = "No students registered. Add students first.",
          );
        } else {
          // TEMP: mark first student present (replace with real matching later)
          await attendanceRepo.markPresent(students.first.id!);
          setState(
            () => _status =
                "Marked Present (temporary demo). Add recognition next.",
          );
        }
      }
    } catch (e) {
      setState(() => _status = "Error: $e");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cam = _cam;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.registerMode ? "Register Face" : "Mark Attendance"),
      ),
      body: cam == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                AspectRatio(
                  aspectRatio: cam.value.aspectRatio,
                  child: CameraPreview(cam),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _busy ? null : _captureAndDetect,
                        icon: const Icon(Icons.camera),
                        label: Text(
                          _busy ? "Processing..." : "Capture & Detect Face",
                        ),
                      ),
                      if (_status != null) ...[
                        const SizedBox(height: 10),
                        Text(_status!, textAlign: TextAlign.center),
                      ],
                      if (_faces.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          "Detected faces: ${_faces.length}",
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (_lastPhoto != null) ...[
                        const SizedBox(height: 10),
                        const Text(
                          "Last photo saved:",
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          _lastPhoto!.path,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../face/face_cropper.dart';
import '../face/face_detector_service.dart';
import '../face/face_matcher.dart';
import '../face/face_recognizer_service.dart';
import '../students/student_model.dart';
import '../students/student_repo.dart';
import 'attendance_repo.dart';

class MarkAttendanceScreen extends StatefulWidget {
  const MarkAttendanceScreen({
    super.key,
    this.registerMode = false,
  });

  final bool registerMode;

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen>
    with WidgetsBindingObserver {
  final StudentRepo _studentRepo = StudentRepo();
  final AttendanceRepo _attendanceRepo = AttendanceRepo();
  final FaceDetectorService _detector = FaceDetectorService();
  final FaceRecognizerService _recognizer = FaceRecognizerService();

  CameraController? _cameraController;
  List<CameraDescription> _cameras = const [];
  CameraLensDirection? _activeLensDirection;
  bool _busy = false;
  bool _cameraChanging = false;
  String? _info;
  Map<String, int>? _lastSummary;
  int _expectedGroupSize = AppConstants.defaultExpectedGroupSize;

  bool get _canCapture {
    final controller = _cameraController;
    return controller != null &&
        controller.value.isInitialized &&
        !_busy &&
        !_cameraChanging &&
        !controller.value.isTakingPicture;
  }

  bool get _canSwitchCamera => _cameras.length > 1 && !_busy && !_cameraChanging;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final controller = _cameraController;
    _cameraController = null;
    controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      controller.dispose();
      _cameraController = null;
      return;
    }

    if (state == AppLifecycleState.resumed) {
      _initializeCamera(lensDirection: _activeLensDirection);
    }
  }

  Future<void> _initializeCamera({CameraLensDirection? lensDirection}) async {
    if (_cameraChanging) return;
    if (mounted) {
      setState(() => _cameraChanging = true);
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _info = 'No camera found on this device.';
          _cameraChanging = false;
        });
        return;
      }

      _cameras = cameras;

      final preferredLens =
          lensDirection ??
          _activeLensDirection ??
          (widget.registerMode
              ? CameraLensDirection.front
              : CameraLensDirection.back);

      final camera = _pickCamera(cameras, preferredLens);

      final controller = CameraController(
        camera,
        ResolutionPreset.max,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      await _configureCameraForQuality(controller);

      if (!mounted) {
        await controller.dispose();
        return;
      }

      final oldController = _cameraController;
      setState(() {
        _cameraController = controller;
        _activeLensDirection = camera.lensDirection;
        _info = null;
        _cameraChanging = false;
      });
      await oldController?.dispose();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _info = 'Camera initialization failed: $e';
        _cameraChanging = false;
      });
    }
  }

  CameraDescription _pickCamera(
    List<CameraDescription> cameras,
    CameraLensDirection preferredLens,
  ) {
    for (final camera in cameras) {
      if (camera.lensDirection == preferredLens) {
        return camera;
      }
    }
    return cameras.first;
  }

  Future<void> _configureCameraForQuality(CameraController controller) async {
    await _safeCameraSetting(() => controller.setFocusMode(FocusMode.auto));
    await _safeCameraSetting(
      () => controller.setFocusPoint(const Offset(0.5, 0.5)),
    );

    await _safeCameraSetting(() => controller.setExposureMode(ExposureMode.auto));
    await _safeCameraSetting(
      () => controller.setExposurePoint(const Offset(0.5, 0.5)),
    );

    await _safeCameraSetting(() => controller.setFlashMode(FlashMode.auto));
    await _safeCameraSetting(() async {
      final minZoom = await controller.getMinZoomLevel();
      final maxZoom = await controller.getMaxZoomLevel();
      final safeZoom = 1.0.clamp(minZoom, maxZoom).toDouble();
      await controller.setZoomLevel(safeZoom);
    });
  }

  Future<void> _safeCameraSetting(Future<void> Function() applySetting) async {
    try {
      await applySetting();
    } catch (_) {
      // Not all devices/platforms support every camera control.
    }
  }

  Future<void> _switchCamera() async {
    if (!_canSwitchCamera) return;

    final current = _activeLensDirection;
    final hasFront = _cameras.any((cam) => cam.lensDirection == CameraLensDirection.front);
    final hasBack = _cameras.any((cam) => cam.lensDirection == CameraLensDirection.back);

    CameraLensDirection nextLens;

    if (current == CameraLensDirection.front && hasBack) {
      nextLens = CameraLensDirection.back;
    } else if (current == CameraLensDirection.back && hasFront) {
      nextLens = CameraLensDirection.front;
    } else {
      final index = _cameras.indexWhere((cam) => cam.lensDirection == current);
      final nextIndex = index < 0 ? 0 : (index + 1) % _cameras.length;
      nextLens = _cameras[nextIndex].lensDirection;
    }

    await _initializeCamera(lensDirection: nextLens);
  }

  String _lensLabel(CameraLensDirection? lens) {
    switch (lens) {
      case CameraLensDirection.front:
        return 'Front Camera';
      case CameraLensDirection.back:
        return 'Back Camera';
      case CameraLensDirection.external:
        return 'External Camera';
      default:
        return 'Camera';
    }
  }

  Future<void> _capture() async {
    final controller = _cameraController;
    if (!_canCapture || controller == null) return;

    setState(() {
      _busy = true;
      _info = null;
    });

    try {
      final shot = await controller.takePicture();
      final bytes = await shot.readAsBytes();

      if (widget.registerMode) {
        await _handleRegistration(bytes, shot.path);
      } else {
        await _handleAttendance(bytes, shot.path);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _info = 'Capture failed: $e');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _handleRegistration(Uint8List imageBytes, String imagePath) async {
    Uint8List? faceBytes;

    if (kIsWeb) {
      faceBytes = FaceCropper.cropCenterFaceJpeg(imageBytes);
    } else {
      final faces = await _detector.detectFacesFromFile(imagePath, maxFaces: 1);
      if (faces.isNotEmpty) {
        faceBytes = FaceCropper.cropBiggestFaceJpeg(imageBytes, faces);
      }
      faceBytes ??= FaceCropper.cropCenterFaceJpeg(imageBytes);
    }

    if (faceBytes == null || faceBytes.isEmpty) {
      if (!mounted) return;
      setState(() => _info = 'No clear face detected. Try again.');
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop({'faceJpegBytes': faceBytes});
  }

  Future<void> _handleAttendance(Uint8List imageBytes, String imagePath) async {
    final students = await _studentRepo.getAll(force: true);
    final candidates = students
        .where((s) => s.id != null && s.embeddingVector != null)
        .toList(growable: false);

    if (candidates.isEmpty) {
      if (!mounted) return;
      setState(() => _info = 'No registered faces found. Add students first.');
      return;
    }

    final cropsAndCount = await _extractFaceCrops(imageBytes, imagePath);
    if (cropsAndCount.crops.isEmpty) {
      if (!mounted) return;
      setState(() => _info = 'No faces detected in the capture.');
      return;
    }

    final threshold = kIsWeb
        ? AppConstants.webFallbackMatchThreshold
        : AppConstants.faceMatchThreshold;

    final match = await _matchStudents(
      cropsAndCount.crops,
      candidates,
      threshold,
    );

    final summary = await _attendanceRepo.markGroupAttendanceWithSummary(
      presentStudentIds: match.presentIds,
      expectedGroupSize: _expectedGroupSize,
      detectedFaces: cropsAndCount.detectedFaces,
      matchedFaces: match.presentIds.length,
      recognizedNames: match.recognizedNames,
      mode: AppConstants.modeGroupPhoto,
    );

    if (!mounted) return;

    setState(() {
      _lastSummary = summary;
      _info =
          'Attendance saved. Present: ${summary['present']}, Absent: ${summary['absent']}';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved attendance: ${summary['present']} present, ${summary['absent']} absent',
        ),
      ),
    );
  }

  Future<_CropResult> _extractFaceCrops(
    Uint8List imageBytes,
    String imagePath,
  ) async {
    if (kIsWeb) {
      final grid = FaceCropper.buildWebGridFaceCrops(
        imageBytes,
        targetCount: _expectedGroupSize,
      );
      return _CropResult(crops: grid, detectedFaces: grid.length);
    }

    final faces = await _detector.detectFacesFromFile(
      imagePath,
      maxFaces: AppConstants.maxFacesToProcess,
    );

    var crops = FaceCropper.cropFacesJpeg(imageBytes, faces);
    if (crops.isEmpty) {
      final fallback = FaceCropper.cropCenterFaceJpeg(imageBytes);
      if (fallback != null) {
        crops = <Uint8List>[fallback];
      }
    }

    return _CropResult(
      crops: crops,
      detectedFaces: faces.isEmpty ? crops.length : faces.length,
    );
  }

  Future<_MatchResult> _matchStudents(
    List<Uint8List> faceCrops,
    List<Student> students,
    double threshold,
  ) async {
    final present = <int>{};
    final names = <String>[];

    for (final crop in faceCrops) {
      final embedding = await _recognizer.getEmbedding(crop);
      if (embedding == null) continue;

      Student? bestStudent;
      var bestScore = -1.0;

      for (final student in students) {
        final id = student.id;
        final storedEmbedding = student.embeddingVector;
        if (id == null || storedEmbedding == null) continue;
        if (storedEmbedding.length != embedding.length) continue;

        final score = FaceMatcher.cosineSimilaritySafe(
          FaceMatcher.normalize(embedding),
          FaceMatcher.normalize(storedEmbedding),
        );

        if (score > bestScore) {
          bestScore = score;
          bestStudent = student;
        }
      }

      if (bestStudent != null && bestScore >= threshold) {
        final id = bestStudent.id;
        if (id != null && present.add(id)) {
          names.add(bestStudent.name);
        }
      }
    }

    return _MatchResult(presentIds: present, recognizedNames: names);
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.registerMode ? 'Capture Face' : 'Mark Attendance';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          if (!widget.registerMode) _buildExpectedSizeControl(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
              child: _buildCameraFrame(),
            ),
          ),
          if (_lastSummary != null && !widget.registerMode) _buildSummaryCard(),
          if (_info != null) _buildInfoBanner(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
              child: FilledButton.icon(
                onPressed: _canCapture ? _capture : null,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        widget.registerMode
                            ? Icons.camera_front_outlined
                            : Icons.camera_alt_outlined,
                      ),
                label: Text(
                  widget.registerMode
                      ? 'Capture Face'
                      : 'Capture Group and Mark',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraFrame() {
    final controller = _cameraController;
    final scheme = Theme.of(context).colorScheme;

    final preview =
        controller == null || !controller.value.isInitialized || _cameraChanging
        ? const Center(child: CircularProgressIndicator())
        : AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: CameraPreview(controller),
          );

    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1D1838), Color(0xFF090A14)],
              ),
            ),
            child: Center(child: preview),
          ),
        ),
        Positioned(
          top: 12,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Colors.black.withValues(alpha: 0.45),
            ),
            child: Text(
              '${widget.registerMode ? 'Registration Mode' : 'Attendance Mode'}  |  ${_lensLabel(_activeLensDirection)}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ),
        if (_cameras.length > 1)
          Positioned(
            top: 12,
            right: 12,
            child: IconButton.filledTonal(
              onPressed: _canSwitchCamera ? _switchCamera : null,
              tooltip: 'Switch camera',
              icon: const Icon(Icons.flip_camera_android_outlined),
            ),
          ),
        if (_busy)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.32),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: scheme.primaryContainer.withValues(alpha: 0.92),
                  ),
                  child: Text(
                    'Processing capture...',
                    style: TextStyle(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildExpectedSizeControl() {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.groups_2_outlined, color: scheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Expected group size: $_expectedGroupSize',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              Slider(
                value: _expectedGroupSize.toDouble(),
                min: AppConstants.minGroupSize.toDouble(),
                max: AppConstants.maxGroupSize.toDouble(),
                divisions: AppConstants.maxGroupSize - AppConstants.minGroupSize,
                label: '$_expectedGroupSize',
                onChanged: _busy
                    ? null
                    : (value) {
                        setState(() {
                          _expectedGroupSize = value.round();
                        });
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    final summary = _lastSummary!;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.primaryContainer.withValues(alpha: 0.9),
              scheme.secondaryContainer.withValues(alpha: 0.85),
            ],
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: _SummaryValue(
                label: 'Present',
                value: '${summary['present'] ?? 0}',
              ),
            ),
            Expanded(
              child: _SummaryValue(
                label: 'Absent',
                value: '${summary['absent'] ?? 0}',
              ),
            ),
            Expanded(
              child: _SummaryValue(
                label: 'Total',
                value: '${summary['total'] ?? 0}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBanner() {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: scheme.errorContainer.withValues(alpha: 0.95),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: scheme.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _info!,
                style: TextStyle(
                  color: scheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: scheme.onPrimaryContainer,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: scheme.onPrimaryContainer.withValues(alpha: 0.86),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CropResult {
  const _CropResult({
    required this.crops,
    required this.detectedFaces,
  });

  final List<Uint8List> crops;
  final int detectedFaces;
}

class _MatchResult {
  const _MatchResult({
    required this.presentIds,
    required this.recognizedNames,
  });

  final Set<int> presentIds;
  final List<String> recognizedNames;
}

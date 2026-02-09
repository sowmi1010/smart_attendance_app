import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /* =========================================================
     ORIENTATION LOCK (recommended for camera apps)
     ========================================================= */
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  /* =========================================================
     STATUS BAR STYLE
     ========================================================= */
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  /* =========================================================
     GLOBAL ERROR GUARD (production safety)
     ========================================================= */

  runZonedGuarded(
    () {
      runApp(const SmartAttendanceApp());
    },
    (error, stack) {
      debugPrint('Unhandled error: $error');
    },
  );
}

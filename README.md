# Smart Attendance

Smart Attendance is a Flutter app for managing student attendance using camera-based face capture, local face matching, and offline report tracking.

## What This Project Does

- Register students with ID, name, and face profile.
- Capture a group photo and mark attendance automatically.
- Save attendance sessions locally in SQLite.
- Show reports with session logs, daily present/absent list, and 7-day analytics trend.

## Current Feature Status

- Student management: add, search, delete
- Face capture for registration
- Group attendance capture with expected group size control
- Attendance summary (present/absent/total)
- Local reporting dashboard
- Camera permission support (Android/iOS)

## Important Note

`lib/features/face/face_recognizer_service.dart` currently uses a placeholder embedding generator (not a production face-recognition model).

This is good for app flow/demo purposes, but for real deployment you should replace it with a real TFLite/ONNX face embedding model.

## Tech Stack

- Flutter (Material 3)
- `camera`
- `google_mlkit_face_detection`
- `sqflite`
- `permission_handler`
- `image`

## Project Structure

```text
lib/
  core/
    db/app_db.dart
    constants.dart
  features/
    students/      # add/search/delete student profiles
    attendance/    # capture attendance + reports
    face/          # crop, detect, compare, embed
    reports/       # reports entry screen
  app.dart
  main.dart
```

## Local Database (SQLite)

Tables created in `lib/core/db/app_db.dart`:

- `students`
- `attendance_sessions`
- `attendance_log`

## Prerequisites

- Flutter SDK installed
- Dart SDK compatible with `pubspec.yaml` (`^3.10.8`)
- Android Studio or VS Code with Flutter extension
- Physical Android/iOS device recommended for camera testing

## Setup and Run

```bash
flutter pub get
flutter run
```

Run for specific platform:

```bash
flutter run -d android
flutter run -d ios
flutter run -d windows
flutter run -d chrome
```

## Typical Usage Flow

1. Open **Directory** tab.
2. Add students and capture face during registration.
3. Open **Attendance** tab and set expected group size.
4. Capture group image to mark attendance.
5. Open **Reports** tab to view logs and analytics.



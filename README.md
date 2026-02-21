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

## ScreenShot

<img width="1220" height="2712" alt="Screenshot_20260221-101606_smart_attendance" src="https://github.com/user-attachments/assets/9f4ddb2e-4a2d-4ff5-b89e-79dac5ebdae0" />

<img width="1220" height="2712" alt="Screenshot_20260221-101611_smart_attendance" src="https://github.com/user-attachments/assets/9778718f-1945-4c53-b1c4-89723ab1157a" />

<img width="1220" height="2712" alt="Screenshot_20260221-101614_smart_attendance" src="https://github.com/user-attachments/assets/f240de88-c350-4d60-8c89-5e434745e923" />

<img width="1220" height="2712" alt="Screenshot_20260221-101621_smart_attendance" src="https://github.com/user-attachments/assets/31da0797-f234-4cc1-85cc-4c3e0bc4d95c" />

<img width="1220" height="2712" alt="Screenshot_20260221-101626_smart_attendance" src="https://github.com/user-attachments/assets/9157e4cb-32d5-4aa8-bce6-016bded51c77" />

<img width="1220" height="2712" alt="Screenshot_20260221-101637_smart_attendance" src="https://github.com/user-attachments/assets/bc6555b5-ab88-4112-ab8f-4e491fa6c9f6" />

<img width="1220" height="2712" alt="Screenshot_20260221-101629_smart_attendance" src="https://github.com/user-attachments/assets/43f083dd-db5d-47f6-a2b7-1470ddff855a" />

<img width="1220" height="2712" alt="Screenshot_20260221-101631_smart_attendance" src="https://github.com/user-attachments/assets/765fce9c-ccb3-4b11-bd1e-3ddba429670a" />


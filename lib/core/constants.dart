class AppConstants {
  static const double faceMatchThreshold = 0.78;
  static const double webFallbackMatchThreshold = 0.73;
  static const int maxFacesToProcess = 60;

  static const int minGroupSize = 20;
  static const int maxGroupSize = 50;
  static const int defaultExpectedGroupSize = 30;

  static const String present = 'Present';
  static const String absent = 'Absent';

  static const String modeGroupPhoto = 'GROUP_PHOTO';
  static const String modeManual = 'MANUAL';

  static const int maxRecentLogs = 60;

  static const Duration animationFast = Duration(milliseconds: 200);
  static const Duration animationMedium = Duration(milliseconds: 420);
  static const Duration animationSlow = Duration(milliseconds: 700);

  static const String appName = 'Smart Attendance';
}

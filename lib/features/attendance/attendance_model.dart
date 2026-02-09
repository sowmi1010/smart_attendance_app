import '../../core/constants.dart';

class AttendanceRow {
  final int? id;
  final int studentId;
  final String date;
  final String time;
  final String status;

  const AttendanceRow({
    this.id,
    required this.studentId,
    required this.date,
    required this.time,
    required this.status,
  });

  bool get isPresent => status == AppConstants.present;
  bool get isAbsent => status == AppConstants.absent;

  Map<String, Object?> toMap() => {
    'id': id,
    'studentId': studentId,
    'date': date,
    'time': time,
    'status': status,
  };

  static AttendanceRow fromMap(Map<String, Object?> map) => AttendanceRow(
    id: map['id'] as int?,
    studentId: map['studentId'] as int,
    date: map['date'] as String,
    time: map['time'] as String,
    status: map['status'] as String,
  );
}

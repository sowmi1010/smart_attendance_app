class AttendanceRow {
  final int? id;
  final int studentId;
  final String date; // yyyy-mm-dd
  final String time; // HH:mm:ss
  final String status;

  AttendanceRow({
    this.id,
    required this.studentId,
    required this.date,
    required this.time,
    required this.status,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'studentId': studentId,
    'date': date,
    'time': time,
    'status': status,
  };

  static AttendanceRow fromMap(Map<String, Object?> m) => AttendanceRow(
    id: m['id'] as int?,
    studentId: m['studentId'] as int,
    date: m['date'] as String,
    time: m['time'] as String,
    status: m['status'] as String,
  );
}

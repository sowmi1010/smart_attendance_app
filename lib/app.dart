import 'package:flutter/material.dart';
import 'features/attendance/mark_attendance_screen.dart';
import 'features/reports/reports_entry.dart'; // created below
import 'features/students/student_list_screen.dart';

class SmartAttendanceApp extends StatelessWidget {
  const SmartAttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Attendance',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;

  final pages = const [
    MarkAttendanceScreen(),
    StudentListScreen(),
    ReportsEntry(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.camera_alt),
            label: "Attendance",
          ),
          NavigationDestination(icon: Icon(Icons.people), label: "Students"),
          NavigationDestination(icon: Icon(Icons.analytics), label: "Reports"),
        ],
      ),
    );
  }
}

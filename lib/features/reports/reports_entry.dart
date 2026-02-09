import 'package:flutter/material.dart';
import '../attendance/reports_screen.dart';

class ReportsEntry extends StatelessWidget {
  const ReportsEntry({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: const SafeArea(child: ReportsScreen()),
    );
  }

  /* =========================================================
      CLEAN ROUTE HELPER (optional future use)
     ========================================================= */

  static Route route() {
    return MaterialPageRoute(builder: (_) => const ReportsEntry());
  }
}

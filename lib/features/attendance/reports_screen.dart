import 'package:flutter/material.dart';
import 'attendance_repo.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final repo = AttendanceRepo();

  String _date = _today();

  static String _today() {
    final now = DateTime.now();
    return "${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Reports"),
        actions: [
          IconButton(
            icon: const Icon(Icons.today),
            onPressed: () => setState(() => _date = _today()),
          ),
        ],
      ),
      body: Column(
        children: [
          ListTile(
            title: const Text("Date (yyyy-mm-dd)"),
            subtitle: Text(_date),
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () async {
                final ctrl = TextEditingController(text: _date);
                final newDate = await showDialog<String>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text("Enter date"),
                    content: TextField(controller: ctrl),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text("Cancel"),
                      ),
                      ElevatedButton(
                        onPressed: () =>
                            Navigator.pop(context, ctrl.text.trim()),
                        child: const Text("OK"),
                      ),
                    ],
                  ),
                );
                if (newDate != null && newDate.isNotEmpty) {
                  setState(() => _date = newDate);
                }
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<Map<String, Object?>>>(
              future: repo.getByDate(_date),
              builder: (context, snap) {
                if (!snap.hasData)
                  return const Center(child: CircularProgressIndicator());
                final rows = snap.data!;
                if (rows.isEmpty)
                  return const Center(
                    child: Text("No attendance for this date."),
                  );
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final r = rows[i];
                    return ListTile(
                      title: Text("${r['rollNo']} • ${r['name']}"),
                      subtitle: Text("${r['date']}  ${r['time']}"),
                      trailing: Text("${r['status']}"),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

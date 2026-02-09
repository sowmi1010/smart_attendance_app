import 'package:flutter/material.dart';

import '../../core/constants.dart';
import 'attendance_repo.dart';
import 'attendance_session_model.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final repo = AttendanceRepo();

  String _date = AttendanceRepo.dateFrom(DateTime.now());
  String _statusFilter = 'All';
  String _search = '';
  bool _sessionForSelectedDateOnly = true;

  Future<void> _pickDate() async {
    DateTime initialDate;
    try {
      initialDate = DateTime.parse(_date);
    } catch (_) {
      initialDate = DateTime.now();
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = AttendanceRepo.dateFrom(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Attendance Reports'),
          actions: [
            TextButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event),
              label: Text(_date),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.history), text: 'Session Log'),
              Tab(icon: Icon(Icons.list_alt), text: 'Daily Log'),
              Tab(icon: Icon(Icons.stacked_bar_chart), text: 'Analytics'),
            ],
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFF2ECFF), Color(0xFFEFF2FF), Color(0xFFF8EEFF)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: TabBarView(
            children: [
              _SessionLogsTab(
                repo: repo,
                date: _date,
                onlySelectedDate: _sessionForSelectedDateOnly,
                onToggleScope: (value) {
                  setState(() => _sessionForSelectedDateOnly = value);
                },
              ),
              _DailyLogTab(
                repo: repo,
                date: _date,
                statusFilter: _statusFilter,
                search: _search,
                onStatusFilterChanged: (value) {
                  setState(() => _statusFilter = value);
                },
                onSearchChanged: (value) {
                  setState(() => _search = value);
                },
              ),
              _AnalyticsTab(repo: repo, date: _date),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionLogsTab extends StatelessWidget {
  final AttendanceRepo repo;
  final String date;
  final bool onlySelectedDate;
  final ValueChanged<bool> onToggleScope;

  const _SessionLogsTab({
    required this.repo,
    required this.date,
    required this.onlySelectedDate,
    required this.onToggleScope,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AttendanceSessionLog>>(
      future: repo.getRecentSessionLogs(
        forDate: onlySelectedDate ? date : null,
        limit: AppConstants.maxRecentLogs,
      ),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final logs = snap.data!;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        onlySelectedDate
                            ? 'Showing logs for $date'
                            : 'Showing latest capture logs',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Switch(value: onlySelectedDate, onChanged: onToggleScope),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (logs.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Center(child: Text('No capture logs available.')),
              )
            else
              ...logs.map(
                (log) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _SessionLogCard(log: log),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SessionLogCard extends StatelessWidget {
  final AttendanceSessionLog log;
  const _SessionLogCard({required this.log});

  @override
  Widget build(BuildContext context) {
    final total = log.presentCount + log.absentCount;
    final rate = total == 0 ? 0 : (log.presentCount * 100 / total);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${log.date} ${log.time}',
                    style: const TextStyle(
                      color: Color(0xFF7C3AED),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  log.mode,
                  style: TextStyle(
                    color: Colors.blueGrey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _LogChip(label: 'Expected', value: '${log.expectedGroupSize}'),
                _LogChip(label: 'Detected', value: '${log.detectedFaces}'),
                _LogChip(label: 'Matched', value: '${log.matchedFaces}'),
                _LogChip(label: 'Present', value: '${log.presentCount}'),
                _LogChip(label: 'Absent', value: '${log.absentCount}'),
                _LogChip(label: 'Rate', value: '${rate.toStringAsFixed(1)}%'),
              ],
            ),
            if (log.recognizedNames.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Recognized: ${log.recognizedNames.take(8).join(', ')}'
                '${log.recognizedNames.length > 8 ? ' +' : ''}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LogChip extends StatelessWidget {
  final String label;
  final String value;
  const _LogChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4FA),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: Colors.black,
        ),
      ),
    );
  }
}

class _DailyLogTab extends StatelessWidget {
  final AttendanceRepo repo;
  final String date;
  final String statusFilter;
  final String search;
  final ValueChanged<String> onStatusFilterChanged;
  final ValueChanged<String> onSearchChanged;

  const _DailyLogTab({
    required this.repo,
    required this.date,
    required this.statusFilter,
    required this.search,
    required this.onStatusFilterChanged,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, Object?>>>(
      future: repo.getByDate(date, statusFilter: statusFilter, query: search),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rows = snap.data!;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      onChanged: onSearchChanged,
                      decoration: const InputDecoration(
                        hintText: 'Search by name or student ID',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        _FilterChip(
                          label: 'All',
                          selected: statusFilter == 'All',
                          onTap: () => onStatusFilterChanged('All'),
                        ),
                        _FilterChip(
                          label: 'Present',
                          selected: statusFilter == 'Present',
                          onTap: () => onStatusFilterChanged('Present'),
                        ),
                        _FilterChip(
                          label: 'Absent',
                          selected: statusFilter == 'Absent',
                          onTap: () => onStatusFilterChanged('Absent'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (rows.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Center(child: Text('No records for this filter/date.')),
              )
            else
              ...rows.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _DailyLogRow(row: r),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DailyLogRow extends StatelessWidget {
  final Map<String, Object?> row;
  const _DailyLogRow({required this.row});

  @override
  Widget build(BuildContext context) {
    final isPresent = row['status'] == 'Present';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isPresent
              ? const Color(0xFF2E7D32).withValues(alpha: 0.15)
              : const Color(0xFFE76F51).withValues(alpha: 0.15),
          child: Icon(
            isPresent ? Icons.check_circle_outline : Icons.cancel_outlined,
            color: isPresent
                ? const Color(0xFF2E7D32)
                : const Color(0xFFC44900),
          ),
        ),
        title: Text(
          '${row['rollNo']} - ${row['name']}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text('${row['date']}  ${row['time']}'),
        trailing: Text(
          '${row['status']}',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: isPresent
                ? const Color(0xFF2E7D32)
                : const Color(0xFFC44900),
          ),
        ),
      ),
    );
  }
}

class _AnalyticsTab extends StatelessWidget {
  final AttendanceRepo repo;
  final String date;
  const _AnalyticsTab({required this.repo, required this.date});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, num>>(
      future: repo.getDashboardMetrics(date),
      builder: (context, summarySnap) {
        final summary =
            summarySnap.data ??
            const {
              'totalStudents': 0,
              'present': 0,
              'absent': 0,
              'attendanceRate': 0.0,
            };

        return FutureBuilder<List<Map<String, Object?>>>(
          future: repo.getRecentDateSummaries(days: 7),
          builder: (context, trendSnap) {
            if (!summarySnap.hasData || !trendSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final trend = trendSnap.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'Total',
                        value: '${summary['totalStudents']}',
                        color: const Color(0xFF5B21B6),
                        icon: Icons.groups_2_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryCard(
                        title: 'Present',
                        value: '${summary['present']}',
                        color: const Color(0xFF2E7D32),
                        icon: Icons.how_to_reg,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryCard(
                        title: 'Absent',
                        value: '${summary['absent']}',
                        color: const Color(0xFFC44900),
                        icon: Icons.person_off_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Attendance Rate',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(summary['attendanceRate'] as num).toStringAsFixed(1)}%',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF5B21B6),
                          ),
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (summary['attendanceRate'] as num) / 100,
                          minHeight: 10,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Last 7 Days Trend',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        if (trend.isEmpty)
                          const Text('No trend data yet.')
                        else
                          ...trend.map(
                            (row) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _TrendRow(row: row),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _TrendRow extends StatelessWidget {
  final Map<String, Object?> row;
  const _TrendRow({required this.row});

  @override
  Widget build(BuildContext context) {
    final present = row['present'] as int? ?? 0;
    final absent = row['absent'] as int? ?? 0;
    final total = present + absent;
    final ratio = total == 0 ? 0.0 : present / total;

    return Row(
      children: [
        SizedBox(
          width: 92,
          child: Text(
            '${row['date']}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 9,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$present/$total',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final IconData icon;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              title,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

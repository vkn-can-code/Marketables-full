// lib/widgets/mentor_scheduled_completed_missed.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

enum MentorPeriod { month, week }

class MentorScheduledCompletedMissed extends StatefulWidget {
  final String userId;
  final DateTime? anchor;

  const MentorScheduledCompletedMissed({
    super.key,
    required this.userId,
    this.anchor,
  });

  @override
  State<MentorScheduledCompletedMissed> createState() =>
      _MentorScheduledCompletedMissedState();
}

class _MentorScheduledCompletedMissedState
    extends State<MentorScheduledCompletedMissed> {
  final _fs = FirebaseFirestore.instance;

  MentorPeriod _period = MentorPeriod.month;
  bool _loading = true;
  String? _error;

  int _scheduled = 0;
  int _completed = 0;
  int _missed = 0;

  DateTime get _now => widget.anchor ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  (DateTime, DateTime) _monthBounds(DateTime d) {
    final start = DateTime(d.year, d.month, 1);
    final end = DateTime(d.year, d.month + 1, 1);
    return (start, end);
  }

  (DateTime, DateTime) _weekBounds(DateTime d) {
    final weekday = d.weekday; // Mon=1..Sun=7
    final start = DateTime(d.year, d.month, d.day)
        .subtract(Duration(days: weekday - 1));
    final end = start.add(const Duration(days: 7));
    return (start, end);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final range =
          _period == MentorPeriod.month ? _monthBounds(_now) : _weekBounds(_now);
      final startTs = Timestamp.fromDate(range.$1);
      final endTs = Timestamp.fromDate(range.$2);

      // Assumptions:
      // tasks where role == "mentor" (or position == mentor) and assignedTo == userId
      // status: "scheduled" | "completed" | "missed" (or derive missed via dueDate < now && not completed)
      final q = await _fs
          .collection('tasks')
          .where('assignedTo', isEqualTo: widget.userId)
          .where('role', isEqualTo: 'mentor')
          .where('createdAt', isGreaterThanOrEqualTo: startTs)
          .where('createdAt', isLessThan: endTs)
          .get();

      int scheduled = 0;
      int completed = 0;
      int missed = 0;

      for (final d in q.docs) {
        final m = d.data() as Map<String, dynamic>;
        final s = (m['status'] ?? '').toString().toLowerCase();

        if (s == 'completed' || s == 'done') {
          completed++;
        } else {
          // Treat other states as scheduled; and if dueDate has passed, mark missed
          scheduled++;
          final due = m['dueDate'];
          if (due is Timestamp && due.toDate().isBefore(DateTime.now())) {
            // not completed & past due -> missed
            missed++;
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _scheduled = scheduled;
        _completed = completed;
        _missed = missed;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthLabel =
        '${_now.year}-${_now.month.toString().padLeft(2, '0')}'; // e.g., 2025-11

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title + period toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Mentor — Scheduled vs Completed vs Missed',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                DropdownButton<MentorPeriod>(
                  value: _period,
                  underline: const SizedBox.shrink(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _period = v);
                    _load();
                  },
                  items: const [
                    DropdownMenuItem(
                        value: MentorPeriod.month, child: Text('Monthly')),
                    DropdownMenuItem(
                        value: MentorPeriod.week, child: Text('Weekly')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _period == MentorPeriod.month
                  ? 'Month: $monthLabel'
                  : 'Week of ${_weekBounds(_now).$1.day}-${_weekBounds(_now).$2.subtract(const Duration(days: 1)).day} ${_now.month}',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),

            if (_loading)
              const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              Text('Failed to load: $_error',
                  style: const TextStyle(color: Colors.red))
            else if (_scheduled == 0 && _completed == 0 && _missed == 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('No data for this period'),
              )
            else
              SizedBox(
                height: 240,
                child: BarChart(
                  BarChartData(
                    gridData: FlGridData(show: true),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 24,
                          getTitlesWidget: (value, meta) {
                            // single group "Nov" / "Week"
                            final label = _period == MentorPeriod.month
                                ? _monthShort(_now.month)
                                : 'Week';
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(label, style: const TextStyle(fontSize: 11)),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      BarChartGroupData(
                        x: 0,
                        barsSpace: 10,
                        barRods: [
                          BarChartRodData(toY: _scheduled.toDouble(), width: 10),
                          BarChartRodData(toY: _completed.toDouble(), width: 10),
                          BarChartRodData(toY: _missed.toDouble(), width: 10),
                        ],
                      ),
                    ],
                    barTouchData: BarTouchData(enabled: true),
                  ),
                ),
              ),

            const SizedBox(height: 8),

            // Legend (WRAP to prevent overflow)
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: const [
                _LegendDot(text: 'Scheduled'),
                _LegendDot(text: 'Completed'),
                _LegendDot(text: 'Missed'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _monthShort(int m) {
    const names = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return names[m];
  }
}

class _LegendDot extends StatelessWidget {
  final String text;
  const _LegendDot({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // small default-colored dot; keep simple since fl_chart colors vary by theme
        Container(width: 10, height: 10, decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          shape: BoxShape.circle,
        )),
        const SizedBox(width: 6),
        Text(text),
      ],
    );
  }
}

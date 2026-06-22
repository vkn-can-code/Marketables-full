import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

enum EditorPeriod { month, week }

class EditorScheduledCompletedMissed extends StatefulWidget {
  final String userId;          // editor UID
  final DateTime? anchor;       // optional date (defaults to now)

  const EditorScheduledCompletedMissed({
    super.key,
    required this.userId,
    this.anchor,
  });

  @override
  State<EditorScheduledCompletedMissed> createState() => _EditorScheduledCompletedMissedState();
}

class _EditorScheduledCompletedMissedState extends State<EditorScheduledCompletedMissed> {
  final _fs = FirebaseFirestore.instance;

  bool _loading = true;
  String? _error;
  EditorPeriod _period = EditorPeriod.month;

  // Data model per bucket (week or month)
  // key -> label on X axis (e.g., "Nov W2" or "Nov 2025")
  // values -> map {'scheduled': int, 'completed': int, 'missed': int}
  Map<String, _Bucket> _buckets = {};

  DateTime get _now => widget.anchor ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_period == EditorPeriod.week) {
        final (start, end) = _weekBounds(_now);
        _buckets = await _buildWeekly(_now, start, end);
      } else {
        final (start, end) = _monthBounds(_now);
        _buckets = await _buildMonthly(_now, start, end);
      }
      if (!mounted) return;
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------- Time helpers ----------
  (DateTime, DateTime) _monthBounds(DateTime d) {
    final start = DateTime(d.year, d.month, 1);
    final end = DateTime(d.year, d.month + 1, 1);
    return (start, end);
  }

  (DateTime, DateTime) _weekBounds(DateTime d) {
    final start = DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1)); // Mon
    final end = start.add(const Duration(days: 7)); // [start, end)
    return (start, end);
  }

  String _monthLabel(DateTime d) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[d.month]} ${d.year}';
  }

  String _weekLabel(DateTime d) {
    // Label like "Nov W2"
    final firstOfMonth = DateTime(d.year, d.month, 1);
    // Count Mondays from month start
    var weekStart = _weekBounds(firstOfMonth).$1;
    int index = 1;
    while (weekStart.isBefore(DateTime(d.year, d.month, d.day).add(const Duration(days: 1)))) {
      final next = weekStart.add(const Duration(days: 7));
      if (!next.isBefore(DateTime(d.year, d.month, d.day))) break;
      index++;
      weekStart = next;
    }
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[d.month]} W$index';
  }

  // ---------- Data building ----------
  Future<Map<String, _Bucket>> _buildMonthly(DateTime anchor, DateTime start, DateTime end) async {
    // We aggregate all weekly editor tasks within this month into one bucket.
    final map = <String, _Bucket>{};
    final label = _monthLabel(anchor);
    map[label] = _Bucket();

    // Pull editor tasks
    final tasksSnap = await _fs
        .collection('tasks')
        .where('assignedTo', isEqualTo: widget.userId)
        .where('role', isEqualTo: 'Video Editor')
        .get();

    // Default weekly target is 2 reels/week. Derive how many weeks in the month to scale up.
    final weeksInMonth = _weeksInMonth(start);
    int scheduledTotal = 0;
    int completedTotal = 0;

    for (final t in tasksSnap.docs) {
      final data = t.data() as Map<String, dynamic>;
      final metrics = (data['metrics'] ?? {}) as Map<String, dynamic>;

      // If this task has a weekStart inside the month, count it; else include if dueDate is in month; else include anyway
      final weekStart = (metrics['weekStart'] is Timestamp)
          ? (metrics['weekStart'] as Timestamp).toDate()
          : null;
      final dueDate = (data['dueDate'] is Timestamp)
          ? (data['dueDate'] as Timestamp).toDate()
          : null;

      final intersectsMonth = (weekStart != null && weekStart.isAfter(start.subtract(const Duration(days: 1))) && weekStart.isBefore(end))
          || (dueDate != null && dueDate.isAfter(start.subtract(const Duration(days: 1))) && dueDate.isBefore(end))
          || (weekStart == null && dueDate == null); // be lenient

      if (!intersectsMonth) continue;

      final weeklyTarget = (metrics['weeklyTarget'] is num) ? (metrics['weeklyTarget'] as num).toInt() : 2;
      scheduledTotal += weeklyTarget;

      final completedFromMetrics = (metrics['weeklyCompleted'] is num) ? (metrics['weeklyCompleted'] as num).toInt() : null;
      int completedForThisTask = completedFromMetrics ?? await _countDeliverables(t.reference, start, end);
      completedTotal += completedForThisTask;
    }

    final missed = max(0, scheduledTotal - completedTotal);
    map[label] = _Bucket(scheduled: scheduledTotal, completed: completedTotal, missed: missed);
    return map;
  }

  Future<Map<String, _Bucket>> _buildWeekly(DateTime anchor, DateTime start, DateTime end) async {
    // Create one bucket for the current week only.
    final label = _weekLabel(anchor);
    final b = _Bucket();

    final tasksSnap = await _fs
        .collection('tasks')
        .where('assignedTo', isEqualTo: widget.userId)
        .where('role', isEqualTo: 'Video Editor')
        .get();

    int scheduled = 0;
    int completed = 0;

    for (final t in tasksSnap.docs) {
      final data = t.data() as Map<String, dynamic>;
      final metrics = (data['metrics'] ?? {}) as Map<String, dynamic>;
      final weekStart = (metrics['weekStart'] is Timestamp)
          ? (metrics['weekStart'] as Timestamp).toDate()
          : null;

      // If a task has an explicit weekStart, use it to decide if it belongs to this week.
      // Otherwise, we accept it for the current week too (lenient fallback).
      final isThisWeek = (weekStart == null)
          ? true
          : (weekStart.isAfter(start.subtract(const Duration(days: 1))) && weekStart.isBefore(end));

      if (!isThisWeek) continue;

      final weeklyTarget = (metrics['weeklyTarget'] is num) ? (metrics['weeklyTarget'] as num).toInt() : 2;
      scheduled += weeklyTarget;

      final completedFromMetrics = (metrics['weeklyCompleted'] is num) ? (metrics['weeklyCompleted'] as num).toInt() : null;
      int completedForThisTask = completedFromMetrics ?? await _countDeliverables(t.reference, start, end);
      completed += completedForThisTask;
    }

    final missed = max(0, scheduled - completed);
    return {label: _Bucket(scheduled: scheduled, completed: completed, missed: missed)};
  }

  int _weeksInMonth(DateTime monthStart) {
    final last = DateTime(monthStart.year, monthStart.month + 1, 0);
    var count = 0;
    var p = _weekBounds(monthStart).$1;
    while (p.isBefore(last.add(const Duration(days: 1)))) {
      count++;
      p = p.add(const Duration(days: 7));
    }
    return count.clamp(4, 6);
  }

  Future<int> _countDeliverables(DocumentReference taskRef, DateTime start, DateTime end) async {
    // Optional fallback: /tasks/{taskId}/deliverables where each doc has createdAt
    try {
      final sub = await taskRef.collection('deliverables')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('createdAt', isLessThan: Timestamp.fromDate(end))
          .get();
      return sub.docs.length;
    } catch (_) {
      return 0;
    }
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Video Editor — Scheduled vs Completed vs Missed',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DropdownButton<EditorPeriod>(
                  value: _period,
                  underline: const SizedBox.shrink(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _period = v);
                    _load();
                  },
                  items: const [
                    DropdownMenuItem(value: EditorPeriod.week, child: Text('Weekly')),
                    DropdownMenuItem(value: EditorPeriod.month, child: Text('Monthly')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _period == EditorPeriod.week ? _weekLabel(_now) : _monthLabel(_now),
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 8),

            if (_loading)
              const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text('Failed to load: $_error', style: const TextStyle(color: Colors.red)),
              )
            else
              _buildChart(),
            const SizedBox(height: 8),

            // Legend
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: const [
                _DotLegend(colorIndex: 0, text: 'Scheduled'),
                _DotLegend(colorIndex: 1, text: 'Completed'),
                _DotLegend(colorIndex: 2, text: 'Missed'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart() {
    if (_buckets.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text('No data for this period'),
      );
    }

    final keys = _buckets.keys.toList()..sort();
    final groups = <BarChartGroupData>[];

    for (int i = 0; i < keys.length; i++) {
      final b = _buckets[keys[i]]!;
      groups.add(
        BarChartGroupData(
          x: i,
          barsSpace: 10,
          barRods: [
            BarChartRodData(toY: b.scheduled.toDouble(), width: 10), // color 0
            BarChartRodData(toY: b.completed.toDouble(), width: 10), // color 1
            BarChartRodData(toY: b.missed.toDouble(), width: 10),    // color 2
          ],
        ),
      );
    }

    return SizedBox(
      height: 240,
      child: BarChart(
        BarChartData(
          barGroups: groups,
          gridData: FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= keys.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(keys[idx], style: const TextStyle(fontSize: 10)),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final label = ['Scheduled', 'Completed', 'Missed'][rodIndex];
                return BarTooltipItem(
                  '${keys[group.x.toInt()]}\n$label: ${rod.toY.toInt()}',
                  const TextStyle(fontWeight: FontWeight.w600),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Bucket {
  int scheduled;
  int completed;
  int missed;
  _Bucket({this.scheduled = 0, this.completed = 0, this.missed = 0});
}

class _DotLegend extends StatelessWidget {
  final int colorIndex; // 0=blue,1=green,2=red (uses default fl_chart palette)
  final String text;
  const _DotLegend({required this.colorIndex, required this.text, super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Use three distinct defaults without hardcoding exact hex:
    final swatches = <Color>[
      Colors.blue,   // scheduled
      Colors.green,  // completed
      Colors.red,    // missed
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: swatches[colorIndex], shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

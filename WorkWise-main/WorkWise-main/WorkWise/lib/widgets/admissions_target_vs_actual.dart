// lib/widgets/admissions_target_vs_actual.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum AdmissionsPeriod { month, week }
enum ViewMode { perBatch, cumulative }

class AdmissionsTargetVsActual extends StatefulWidget {
  final String userId;           // counsellor UID
  final DateTime? anchor;        // defaults to now

  const AdmissionsTargetVsActual({
    super.key,
    required this.userId,
    this.anchor,
  });

  @override
  State<AdmissionsTargetVsActual> createState() => _AdmissionsTargetVsActualState();
}

class _AdmissionsTargetVsActualState extends State<AdmissionsTargetVsActual> {
  final _fs = FirebaseFirestore.instance;

  bool _loading = true;
  String? _error;

  AdmissionsPeriod _period = AdmissionsPeriod.month;
  ViewMode _viewMode = ViewMode.perBatch;

  // Data
  Map<String, int> _actualByBatch = {};
  Map<String, int> _targetByBatch = {};

  // Batch name cache (id -> name)
  final Map<String, String> _batchNames = {};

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
      final (start, end) =
          _period == AdmissionsPeriod.month ? _monthBounds(_now) : _weekBounds(_now);

      final actuals = await _fetchActuals(widget.userId, start, end);
      final targets = await _fetchTargets(widget.userId, start, end, period: _period);

      // Resolve batch names (best-effort)
      final ids = {...actuals.keys, ...targets.keys}.toList();
      await _resolveBatchNames(ids);

      if (!mounted) return;
      setState(() {
        _actualByBatch = actuals;
        _targetByBatch = targets;
      });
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
    final base = DateTime(d.year, d.month, d.day);
    final start = base.subtract(Duration(days: base.weekday - 1)); // Monday
    final end = start.add(const Duration(days: 7));
    return (start, end);
  }

  int _weeksInMonth(DateTime d) {
    final first = DateTime(d.year, d.month, 1);
    final last = DateTime(d.year, d.month + 1, 0);
    var p = _weekBounds(first).$1;
    var count = 0;
    while (!p.isAfter(last)) {
      count++;
      p = p.add(const Duration(days: 7));
    }
    return count.clamp(4, 6);
  }

  String _periodLabel(DateTime now) {
    if (_period == AdmissionsPeriod.month) {
      return DateFormat('MMM yyyy').format(now);
    } else {
      final (s, e) = _weekBounds(now);
      final df = DateFormat('d MMM');
      return '${df.format(s)} — ${df.format(e.subtract(const Duration(days: 1)))}';
    }
  }

  // ---------- Firestore ----------
  Future<Map<String, int>> _fetchActuals(String uid, DateTime start, DateTime end) async {
    final q = await _fs
        .collection('admissions')
        .where('counsellorId', isEqualTo: uid)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .get();

    final byBatch = <String, int>{};
    for (final doc in q.docs) {
      final m = doc.data();
      final batchId = (m['batch'] ?? '').toString();
      if (batchId.isEmpty) continue;
      byBatch[batchId] = (byBatch[batchId] ?? 0) + 1;
    }
    return byBatch;
  }

  Future<Map<String, int>> _fetchTargets(
    String uid,
    DateTime start,
    DateTime end, {
    required AdmissionsPeriod period,
  }) async {
    final monthStart = DateTime(start.year, start.month, 1);

    final q = await _fs
        .collection('tasks')
        .where('assignedTo', isEqualTo: uid)
        .where('role', isEqualTo: 'Admission Counsellor')
        .get();

    final byBatchMonthlyTarget = <String, int>{};

    for (final d in q.docs) {
      final data = d.data();
      final metrics = (data['metrics'] ?? {}) as Map<String, dynamic>;
      final batchId = (metrics['batchId'] ?? '').toString();
      final monthlyTarget = metrics['monthlyTarget'];
      final targetMonth = metrics['targetMonth'];

      if (batchId.isEmpty || monthlyTarget is! num) continue;

      if (targetMonth is Timestamp) {
        final tm = targetMonth.toDate();
        final sameMonth = (tm.year == monthStart.year && tm.month == monthStart.month);
        if (!sameMonth) continue;
      }

      byBatchMonthlyTarget[batchId] =
          (byBatchMonthlyTarget[batchId] ?? 0) + monthlyTarget.toInt();
    }

    if (period == AdmissionsPeriod.month) return byBatchMonthlyTarget;

    // Weekly derived target
    final w = _weeksInMonth(monthStart);
    return byBatchMonthlyTarget.map((b, m) => MapEntry(b, (m / w).ceil()));
  }

  Future<void> _resolveBatchNames(List<String> batchIds) async {
    final need = batchIds.where((id) => id.isNotEmpty && !_batchNames.containsKey(id)).toList();
    if (need.isEmpty) return;

    // Fetch individually (keeps it simple). You can batch or use whereIn (<=10) if preferred.
    for (final id in need) {
      try {
        final doc = await _fs.collection('batches').doc(id).get();
        final name = (doc.data()?['name'] ?? '').toString();
        _batchNames[id] = name.isEmpty ? id.substring(0, id.length.clamp(0, 6)) : name;
      } catch (_) {
        _batchNames[id] = id.substring(0, id.length.clamp(0, 6));
      }
    }
  }

  String _labelForBatch(String id) {
    final v = _batchNames[id];
    if (v == null || v.isEmpty) return id;
    // Keep short axis labels
    return v.length > 12 ? '${v.substring(0, 12)}…' : v;
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    final periodText = _periodLabel(_now);

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Admissions — Target vs Actual',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                // Period selector
                DropdownButton<AdmissionsPeriod>(
                  value: _period,
                  underline: const SizedBox.shrink(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _period = v);
                    _load();
                  },
                  items: const [
                    DropdownMenuItem(value: AdmissionsPeriod.month, child: Text('Monthly')),
                    DropdownMenuItem(value: AdmissionsPeriod.week, child: Text('Weekly')),
                  ],
                ),
                const SizedBox(width: 6),
                // View mode
                DropdownButton<ViewMode>(
                  value: _viewMode,
                  underline: const SizedBox.shrink(),
                  onChanged: (v) => setState(() => _viewMode = v!),
                  items: const [
                    DropdownMenuItem(value: ViewMode.perBatch, child: Text('Per batch')),
                    DropdownMenuItem(value: ViewMode.cumulative, child: Text('Cumulative')),
                  ],
                ),
              ],
            ),

            // Subtitle (period label)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 8),
              child: Text(periodText, style: Theme.of(context).textTheme.labelMedium),
            ),

            // Legend
            Row(
              children: [
                _legendDot(Colors.teal, 'Target'),
                const SizedBox(width: 12),
                _legendDot(Colors.indigo, 'Actual'),
              ],
            ),
            const SizedBox(height: 8),

            if (_loading)
              const SizedBox(height: 240, child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text('Failed to load: $_error', style: const TextStyle(color: Colors.red)),
              )
            else
              _buildBarChart(),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color c, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildBarChart() {
    // batches list or single 'Total' for cumulative
    List<String> keys;
    if (_viewMode == ViewMode.cumulative) {
      keys = const ['__TOTAL__'];
    } else {
      keys = {..._targetByBatch.keys, ..._actualByBatch.keys}.toList()..sort();
    }

    if (keys.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text('No data for this period'),
      );
    }

    // Build groups
    final groups = <BarChartGroupData>[];
    double maxY = 0;

    for (int i = 0; i < keys.length; i++) {
      double t, a;

      if (_viewMode == ViewMode.cumulative) {
        t = _targetByBatch.values.fold<int>(0, (p, e) => p + e).toDouble();
        a = _actualByBatch.values.fold<int>(0, (p, e) => p + e).toDouble();
      } else {
        final id = keys[i];
        t = (_targetByBatch[id] ?? 0).toDouble();
        a = (_actualByBatch[id] ?? 0).toDouble();
      }

      maxY = [maxY, t, a].reduce((x, y) => x > y ? x : y);

      groups.add(
        BarChartGroupData(
          x: i,
          barsSpace: 10,
          barRods: [
            BarChartRodData(
              toY: t,
              width: 12,
              color: Colors.teal,
              borderRadius: BorderRadius.circular(4),
            ),
            BarChartRodData(
              toY: a,
              width: 12,
              color: Colors.indigo,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      );
    }

    // Y axis interval (nice integers)
    final interval = _niceInterval(maxY);

    return SizedBox(
      height: 260,
      child: BarChart(
        BarChartData(
          minY: 0,
          maxY: (maxY <= 0) ? 1 : maxY + interval, // a bit of headroom
          barGroups: groups,
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIdx, rod, rodIdx) {
                final isTarget = rod.color == Colors.teal;
                final label = isTarget ? 'Target' : 'Actual';
                return BarTooltipItem('$label: ${rod.toY.toStringAsFixed(0)}', const TextStyle());
              },
            ),
          ),
          gridData: FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            // Left axis — clean integers
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 34,
                interval: interval,
                getTitlesWidget: (v, meta) => Text(
                  v.toInt().toString(),
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ),
            // Hide right & top titles to avoid clutter/crooked look
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            // Bottom axis — batch labels or "Total"
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 38,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= keys.length) return const SizedBox.shrink();
                  final id = keys[idx];
                  final text = (_viewMode == ViewMode.cumulative)
                      ? 'Total'
                      : _labelForBatch(id);
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Transform.rotate(
                      angle: -0.5, // slight tilt for long names
                      child: Text(text, style: const TextStyle(fontSize: 10)),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _niceInterval(double maxY) {
    if (maxY <= 5) return 1;
    if (maxY <= 10) return 2;
    if (maxY <= 25) return 5;
    if (maxY <= 50) return 10;
    if (maxY <= 100) return 20;
    return (maxY / 5).ceilToDouble();
  }
}

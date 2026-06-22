import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

enum CrmPeriod { day, week, month }

class CrmCollectedVsPending extends StatefulWidget {
  final String userId;
  final DateTime? anchor;

  const CrmCollectedVsPending({
    super.key,
    required this.userId,
    this.anchor,
  });

  @override
  State<CrmCollectedVsPending> createState() => _CrmCollectedVsPendingState();
}

class _CrmCollectedVsPendingState extends State<CrmCollectedVsPending> {
  final _fs = FirebaseFirestore.instance;

  bool _loading = true;
  String? _error;
  CrmPeriod _period = CrmPeriod.day;

  Map<String, _CrmBucket> _buckets = {};

  DateTime get _now => widget.anchor ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ------------------- LOAD -------------------
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_period == CrmPeriod.day) {
        _buckets = await _loadDaily();
      } else if (_period == CrmPeriod.week) {
        _buckets = await _loadWeekly();
      } else {
        _buckets = await _loadMonthly();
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

  // ------------------- DAILY -------------------
  Future<Map<String, _CrmBucket>> _loadDaily() async {
    final todayStart = DateTime(_now.year, _now.month, _now.day);
    final tomorrow = todayStart.add(const Duration(days: 1));

    final q = await _fs
        .collection('admissions')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
        .where('createdAt', isLessThan: Timestamp.fromDate(tomorrow))
        .get();

    int collected = 0;
    int pending = 0;

    for (final d in q.docs) {
      final data = d.data();
      final paid = (data['advanceAmount'] ?? 0) as num;
      final studentPending = (data['pendingAmount'] ?? 0) as num;

      if (paid > 0) collected++;
      if (studentPending > 0) pending++;
    }

    return {
      "Today": _CrmBucket(collected: collected, pending: pending),
    };
  }

  // ------------------- WEEKLY -------------------
  Future<Map<String, _CrmBucket>> _loadWeekly() async {
    final startOfWeek =
        _now.subtract(Duration(days: _now.weekday - 1)); // Monday
    final endOfWeek = startOfWeek.add(const Duration(days: 7));

    final q = await _fs
        .collection('admissions')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfWeek))
        .where('createdAt', isLessThan: Timestamp.fromDate(endOfWeek))
        .get();

    final buckets = <String, _CrmBucket>{};

    for (int i = 0; i < 7; i++) {
      final date = startOfWeek.add(Duration(days: i));
      final key = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"][i];
      buckets[key] = _CrmBucket();
    }

    for (final d in q.docs) {
      final data = d.data();
      final dt = (data['createdAt'] as Timestamp).toDate();
      final weekday = dt.weekday - 1;

      final key = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"][weekday];

      if (data['advanceAmount'] > 0) {
        buckets[key]!.collected++;
      }
      if ((data['pendingAmount'] ?? 0) > 0) {
        buckets[key]!.pending++;
      }
    }

    return buckets;
  }

  // ------------------- MONTHLY -------------------
  Future<Map<String, _CrmBucket>> _loadMonthly() async {
    final start = DateTime(_now.year, _now.month, 1);
    final end = DateTime(_now.year, _now.month + 1, 1);

    final q = await _fs
        .collection('admissions')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .get();

    final buckets = <String, _CrmBucket>{
      "Week 1": _CrmBucket(),
      "Week 2": _CrmBucket(),
      "Week 3": _CrmBucket(),
      "Week 4": _CrmBucket(),
    };

    for (final d in q.docs) {
      final data = d.data();
      final dt = (data['createdAt'] as Timestamp).toDate();
      final day = dt.day;

      String bucketKey;
      if (day <= 7) bucketKey = "Week 1";
      else if (day <= 14) bucketKey = "Week 2";
      else if (day <= 21) bucketKey = "Week 3";
      else bucketKey = "Week 4";

      if ((data['advanceAmount'] ?? 0) > 0) buckets[bucketKey]!.collected++;
      if ((data['pendingAmount'] ?? 0) > 0) buckets[bucketKey]!.pending++;
    }

    return buckets;
  }

  // ------------------- BUILD CHART -------------------
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'CRM — Fee Collection (Collected vs Pending)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DropdownButton<CrmPeriod>(
                  value: _period,
                  underline: const SizedBox.shrink(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _period = v);
                    _load();
                  },
                  items: const [
                    DropdownMenuItem(value: CrmPeriod.day, child: Text('Daily')),
                    DropdownMenuItem(value: CrmPeriod.week, child: Text('Weekly')),
                    DropdownMenuItem(value: CrmPeriod.month, child: Text('Monthly')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_loading)
              const SizedBox(
                  height: 220,
                  child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              Text('Failed: $_error', style: const TextStyle(color: Colors.red))
            else
              _buildChart(),

            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              children: const [
                _CrmLegend(color: Colors.green, text: 'Collected'),
                _CrmLegend(color: Colors.red, text: 'Pending'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart() {
    final keys = _buckets.keys.toList();

    final groups = <BarChartGroupData>[];
    for (int i = 0; i < keys.length; i++) {
      final b = _buckets[keys[i]]!;
      groups.add(
        BarChartGroupData(
          x: i,
          barsSpace: 12,
          barRods: [
            BarChartRodData(toY: b.collected.toDouble(), width: 12, color: Colors.green),
            BarChartRodData(toY: b.pending.toDouble(), width: 12, color: Colors.red),
          ],
        ),
      );
    }

    return SizedBox(
      height: 240,
      child: BarChart(
        BarChartData(
          barGroups: groups,
          gridData: FlGridData(show: true),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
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
            leftTitles: AxisTitles(
              sideTitles:
                  SideTitles(showTitles: true, reservedSize: 30),
            ),
          ),
        ),
      ),
    );
  }
}

class _CrmBucket {
  int collected;
  int pending;
  _CrmBucket({this.collected = 0, this.pending = 0});
}

class _CrmLegend extends StatelessWidget {
  final Color color;
  final String text;
  const _CrmLegend({required this.color, required this.text, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 10, height: 10, color: color),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

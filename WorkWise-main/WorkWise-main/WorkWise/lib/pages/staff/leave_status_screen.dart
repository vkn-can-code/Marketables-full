// lib/pages/leave_status_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/leave_request.dart';
import '../../services/leave_repository.dart';
import '../../services/leave_stats_repository.dart';
import '../../state/user_notifier.dart';

const Color kPrimary = Color(0xFF0E2A57);

class LeaveStatusScreen extends StatefulWidget {
  const LeaveStatusScreen({super.key});

  @override
  State<LeaveStatusScreen> createState() => _LeaveStatusScreenState();
}

class _LeaveStatusScreenState extends State<LeaveStatusScreen> {
  final _repo = LeaveRepository();
  final _statsRepo = LeaveStatsRepository();

  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String? _statusFilterForList = 'Approved';

  String _yyyyMM(DateTime dt) => DateFormat('yyyy-MM').format(dt);

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta, 1);
    });
  }

  void _retryRefresh() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserNotifier>().user;
    final uid = user?.uid ?? '';
    final monthTitle = DateFormat('MMMM yyyy').format(_month);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Leave Status',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row: Month + picker
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Leaves this month',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  _MonthPicker(
                    title: monthTitle,
                    onPrev: () => _changeMonth(-1),
                    onNext: () => _changeMonth(1),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Authoritative monthly stats if present; else compute fallback
              StreamBuilder<LeaveStats?>(
                stream: uid.isNotEmpty
                    ? _statsRepo.streamMonth(uid, _yyyyMM(_month))
                    : Stream.value(null),
                builder: (ctxStats, statsSnap) {
                  if (statsSnap.connectionState == ConnectionState.waiting) {
                    return const Expanded(
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (statsSnap.hasError) {
                    final err = statsSnap.error;
                    return Expanded(
                      child: _errorWithRetry(
                        title: 'Failed to load leave stats',
                        details: '$err',
                        onRetry: _retryRefresh,
                      ),
                    );
                  }
                  final LeaveStats? stats = statsSnap.data;

                  // Leaves stream (we always need the list for the bottom half)
                  return StreamBuilder<List<LeaveRequest>>(
                    stream: uid.isNotEmpty
                        ? _repo.streamUserLeaves(
                      userId: uid,
                      month: _month,
                      statusFilter: null, // subscribe to all
                    )
                        : Stream.value([]),
                    builder: (ctxLeaves, leavesSnap) {
                      if (leavesSnap.connectionState == ConnectionState.waiting &&
                          stats == null) {
                        return const Expanded(
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (leavesSnap.hasError) {
                        final err = leavesSnap.error;
                        return Expanded(
                          child: _errorWithRetry(
                            title: 'Failed to load leaves',
                            details: '$err',
                            onRetry: _retryRefresh,
                          ),
                        );
                      }

                      final leaves = leavesSnap.data ?? [];

                      // If stats doc exists, use it for tiles and compute late for a tile
                      if (stats != null) {
                        return FutureBuilder<double>(
                          future: uid.isNotEmpty
                              ? _statsRepo.computeLateLeaves(uid, _month)
                              : Future.value(0.0),
                          builder: (_, lateSnap) {
                            final lateUnits = (lateSnap.data ?? 0.0);
                            final displayLeaves = _applyStatusFilter(leaves);

                            return Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _tile(
                                          'Casual Leaves',
                                          stats.clUsed.toStringAsFixed(1),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _tile(
                                          'Medical Leaves',
                                          stats.mlUsed.toStringAsFixed(1),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _tile(
                                          'Remaining Medical',
                                          stats.mlRemain.toStringAsFixed(1),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _tile(
                                          'Unpaid Leaves',
                                          stats.unpaid.toStringAsFixed(1),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  _tile('Late (0.5 units)', lateUnits.toStringAsFixed(1)),
                                  const SizedBox(height: 16),

                                  // Tabs
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 8,
                                    children: [
                                      _pill('Approved', 'Approved'),
                                      _pill('Pending', 'Pending'),
                                    ],
                                  ),
                                  const SizedBox(height: 8),

                                  Expanded(
                                    child: displayLeaves.isEmpty
                                        ? _emptyRequests()
                                        : ListView.separated(
                                      padding: const EdgeInsets.only(top: 8),
                                      itemCount: displayLeaves.length,
                                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                                      itemBuilder: (_, i) => _reqTile(displayLeaves[i]),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      }

                      // ---------- FALLBACK (no stats doc): compute correctly ----------
                      return FutureBuilder<List<double>>(
                        // [0] = mlCarryIn, [1] = lateUnits
                        future: uid.isNotEmpty
                            ? Future.wait<double>([
                          _statsRepo.getMlCarryIn(uid, _month),
                          _statsRepo.computeLateLeaves(uid, _month),
                        ])
                            : Future.value([0.0, 0.0]),
                        builder: (_, helpersSnap) {
                          if (helpersSnap.connectionState == ConnectionState.waiting) {
                            return const Expanded(
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          if (helpersSnap.hasError) {
                            final err = helpersSnap.error;
                            return Expanded(
                              child: _errorWithRetry(
                                title: 'Failed to compute monthly helpers',
                                details: '$err',
                                onRetry: _retryRefresh,
                              ),
                            );
                          }

                          final double carryInMl = (helpersSnap.data?[0] ?? 0.0);
                          final double lateUnits = (helpersSnap.data?[1] ?? 0.0);

                          // Rules:
                          const double clPaidCapThisMonth = 2.0;
                          const double mlAllocationThisMonth = 0.5;

                          double clUsedApproved = 0.0;
                          double mlUsedPaid = 0.0;
                          double mlUsedUnpaid = 0.0;
                          double unpaidFromClExcess = 0.0;
                          double unpaidExplicit = 0.0;

                          for (final l in leaves) {
                            final statusStr = (l.status ?? '').toLowerCase().trim();
                            if (statusStr != 'approved') continue;

                            final double days = (l.amountDays != null && l.amountDays! > 0)
                                ? l.amountDays!
                                : (l.toDate.difference(l.fromDate).inDays + 1).toDouble();
                            final isPaid = (l.paid == true);
                            final cat = (l.category ?? '').toLowerCase().trim();

                            final isCasual = cat.startsWith('casual') || cat == 'cl';
                            final isMedical =
                                cat.contains('sick') || cat.contains('medical') || cat == 'ml';

                            if (isCasual) {
                              clUsedApproved += days;
                              final excess = clUsedApproved - clPaidCapThisMonth;
                              unpaidFromClExcess = excess > 0 ? excess : 0.0;
                            } else if (isMedical) {
                              if (isPaid) {
                                mlUsedPaid += days;
                              } else {
                                mlUsedUnpaid += days;
                              }
                            } else {
                              if (!isPaid) unpaidExplicit += days;
                            }
                          }

                          // Remaining ML at end of month (carry-out):
                          double mlRemain = (carryInMl + mlAllocationThisMonth) - mlUsedPaid;
                          if (mlRemain < 0) mlRemain = 0.0;

                          final double totalCasual = clUsedApproved;
                          final double totalMedical = mlUsedPaid + mlUsedUnpaid;

                          // Unpaid: CL > 2.0, ML unpaid, anything explicitly unpaid.
                          // (Late is shown separately; add +lateUnits here only if you want it to count as unpaid.)
                          final double totalUnpaid =
                              unpaidFromClExcess + mlUsedUnpaid + unpaidExplicit;

                          final displayLeaves = _applyStatusFilter(leaves);

                          return Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _tile('Casual Leaves', totalCasual.toStringAsFixed(1)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _tile('Medical Leaves', totalMedical.toStringAsFixed(1)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _tile(
                                        'Remaining Medical',
                                        mlRemain.toStringAsFixed(1),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _tile('Unpaid Leaves', totalUnpaid.toStringAsFixed(1)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _tile('Late (0.5 units)', lateUnits.toStringAsFixed(1)),
                                const SizedBox(height: 16),

                                // Tabs
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    _pill('Approved', 'Approved'),
                                    _pill('Pending', 'Pending'),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                Expanded(
                                  child: displayLeaves.isEmpty
                                      ? _emptyRequests()
                                      : ListView.separated(
                                    padding: const EdgeInsets.only(top: 8),
                                    itemCount: displayLeaves.length,
                                    separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                    itemBuilder: (_, i) => _reqTile(displayLeaves[i]),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- helpers --------------------------------------------------------------

  List<LeaveRequest> _applyStatusFilter(List<LeaveRequest> leaves) {
    final String? filter = _statusFilterForList?.toLowerCase().trim();
    if (filter == null || filter.isEmpty) return leaves;
    return leaves.where((l) {
      final s = (l.status ?? '').toLowerCase().trim();
      return s == filter || s.startsWith(filter);
    }).toList();
  }

  Widget _errorWithRetry({
    required String title,
    String? details,
    required VoidCallback onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.redAccent, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (details != null) ...[
              Text(details,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 12),
            ],
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'If the problem persists check Firestore rules or network.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE8ECEF)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        ),
        const SizedBox(width: 8),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );

  Widget _pill(String label, String? value) {
    final selected = _statusFilterForList == value;
    return GestureDetector(
      onTap: () => setState(() => _statusFilterForList = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? kPrimary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? kPrimary : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }

  Widget _reqTile(LeaveRequest r) {
    String status = r.status;
    if (status.toLowerCase().trim() == 'approved') {
      status = (r.paid == true) ? 'Approved (Paid)' : 'Approved (Unpaid)';
    }

    final date =
        '${DateFormat('dd MMM').format(r.fromDate)} - ${DateFormat('dd MMM').format(r.toDate)}';

    final isMedical = (r.category.toLowerCase().contains('sick') ||
        r.category.toLowerCase().contains('medical') ||
        r.category.toLowerCase() == 'ml');

    final showMedicalPrompt = isMedical &&
        r.toDate.difference(r.fromDate).inDays >= 1;

    return Material(
      color: Colors.white,
      elevation: 1,
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        title: Text(
          r.category,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              date,
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            if (r.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                r.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (showMedicalPrompt) ...[
              const SizedBox(height: 4),
              const Text(
                'Please submit a medical certificate for leaves longer than 1 day.',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
        trailing: Chip(label: Text(status)),
      ),
    );
  }

  Widget _emptyRequests() => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.inbox_outlined, size: 56, color: Colors.black26),
          SizedBox(height: 10),
          Text(
            'No leave requests this month',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 6),
          Text(
            'Any new requests you submit will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    ),
  );
}

class _MonthPicker extends StatelessWidget {
  final String title;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _MonthPicker({
    required this.title,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onPrev,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        IconButton(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
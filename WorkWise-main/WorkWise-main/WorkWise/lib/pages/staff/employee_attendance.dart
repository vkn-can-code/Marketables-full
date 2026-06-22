// lib/pages/employee_attendance.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:workwise/state/user_notifier.dart';
import 'package:workwise/state/attendance_notifier.dart';
import '../profilepage.dart';
import 'package:workwise/pages/staff/leaves_home_screen.dart';

// gradient palette (matches other upgraded screens)
const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);

class EmployeeAttendancePage extends StatefulWidget {
  const EmployeeAttendancePage({Key? key}) : super(key: key);

  @override
  State<EmployeeAttendancePage> createState() => _EmployeeAttendancePageState();
}

class _EmployeeAttendancePageState extends State<EmployeeAttendancePage> {
  bool _started = false;

  // ── lifecycle ────────────────────────────────────────────────────────────────
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Get uid once it's available; start only once.
    if (_started) return;
    final uid = context.read<UserNotifier>().uid;
    if (uid == null || uid.isEmpty) return;

    _started = true;
    // Defer to AFTER first frame to avoid notifying during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AttendanceNotifier>().start(uid);
    });
  }

  // ── helpers ─────────────────────────────────────────────────────────────────
  String _fmtHMS(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // Half-Day policy
  bool _isHalfDay(dynamic attDay, int index, List recent) {
    if (attDay.checkIn == null) return false;

    final ci = attDay.checkIn!.toDate();
    final ten15 = DateTime(ci.year, ci.month, ci.day, 10, 15);
    final ten30 = DateTime(ci.year, ci.month, ci.day, 10, 30);

    if (ci.isAfter(ten30)) return true;

    if (ci.isAfter(ten15)) {
      if (index >= 2) {
        final prev1 = recent[index - 1];
        final prev2 = recent[index - 2];

        bool prevLate1 = prev1.checkIn != null &&
            prev1.checkIn!.toDate().isAfter(
              DateTime(prev1.checkIn!.toDate().year, prev1.checkIn!.toDate().month, prev1.checkIn!.toDate().day, 10, 15),
            );
        bool prevLate2 = prev2.checkIn != null &&
            prev2.checkIn!.toDate().isAfter(
              DateTime(prev2.checkIn!.toDate().year, prev2.checkIn!.toDate().month, prev2.checkIn!.toDate().day, 10, 15),
            );

        if (prevLate1 && prevLate2) return true;
      }
    }
    return false;
  }

  // ── build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserNotifier>().user; // watched for UI only
    final att = context.watch<AttendanceNotifier>(); // watched for UI only

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Attendance and Leaves',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700),
        ),
        actions: [],
        // leading: IconButton(
        //   icon: const Icon(Icons.arrow_back, color: Colors.black87),
        //   onPressed: () => Navigator.of(context).maybePop(),
        // ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              const Text('Total Working Hour', style: TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      title: 'Today',
                      value: _fmtHMS(att.todayWorked),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      title: 'This Month',
                      value: _fmtHMS(att.monthWorked),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: _gradientButton(
                  onTap: () {
                    final uid = user?.uid ?? '';
                    if (uid.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('User not signed in')),
                      );
                      return;
                    }

                    final String userName = (user?.name.trim().isNotEmpty == true)
                        ? user!.name
                        : (user?.email ?? 'User');
                    final String officeId = user?.officeId ?? '';

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LeavesHomeScreen(
                          userId: uid,
                          userName: userName,
                          officeId: officeId,
                        ),
                      ),
                    );
                  },
                  icon: Icons.receipt_long_outlined,
                  label: 'Leaves',
                ),
              ),
              const SizedBox(height: 18),

              ..._history(context, att),
            ],
          ),
        ),
      ),
    );
  }

  // gradient button (visual only — preserves behavior)
  Widget _gradientButton({
    required VoidCallback onTap,
    required String label,
    IconData icon = Icons.check_box,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        elevation: 6,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Ink(
            height: 62,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [kPrimary, kPrimaryDark],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: kPrimaryDark.withOpacity(0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statCard({required String title, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            // small gradient dot
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark]),
              ),
            ),
            const SizedBox(width: 6),
            Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  List<Widget> _history(BuildContext context, AttendanceNotifier att) {
    if (att.loading && att.recent.isEmpty) {
      return const [SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))];
    }

    if (att.recent.isEmpty) {
      return [
        const SizedBox(height: 12),
        Text('No attendance records yet.', style: TextStyle(color: Colors.grey.shade600)),
      ];
    }

    final dateFmt = DateFormat('dd MMMM yyyy');
    final timeFmt = DateFormat('hh:mm a');

    final widgets = <Widget>[];
    for (int i = 0; i < att.recent.length; i++) {
      final day = att.recent[i];

      widgets.addAll([
        const SizedBox(height: 18),
        Text(
          _prettyDate(day.date, dateFmt),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _metaTile(
                      title: 'Total Hours',
                      value: _hmsFromSeconds(day.totalSeconds),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _metaTile(
                      title: 'Clock in & Out',
                      value: _inOut(day, timeFmt),
                    ),
                  ),
                ],
              ),
              if (_isHalfDay(day, i, att.recent))
                const Padding(
                  padding: EdgeInsets.only(top: 8.0),
                  child: Text(
                    'Half-Day (Late Login)',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ]);
    }

    return widgets;
  }

  Widget _metaTile({required String title, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 11, color: Colors.black54)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }

  String _prettyDate(Timestamp ts, DateFormat fmt) => fmt.format(ts.toDate());

  String _hmsFromSeconds(int secs) {
    final d = Duration(seconds: secs);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return '${h.toString().padLeft(2,'0')}:${m.toString().padLeft(2,'0')}:${s.toString().padLeft(2,'0')}';
  }

  String _inOut(attDay, DateFormat fmt) {
    final inStr = attDay.checkIn != null ? fmt.format(attDay.checkIn!.toDate()) : '--:--';
    final outStr = attDay.checkOut != null ? fmt.format(attDay.checkOut!.toDate()) : '--:--';
    return '$inStr — $outStr';
  }
}

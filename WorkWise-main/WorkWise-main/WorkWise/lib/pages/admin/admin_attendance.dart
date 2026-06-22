// lib/pages/admin_attendance.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:workwise/pages/staff/leaves_home_screen.dart';

import '../../state/attendance_notifier.dart';
import '../../state/user_notifier.dart';
import '../../services/leave_stats_repository.dart'; // <-- added

const Color kPrimary = Color(0xFF0E2A57);

class AdminAttendancePage extends StatefulWidget {
  const AdminAttendancePage({Key? key}) : super(key: key);

  @override
  State<AdminAttendancePage> createState() => _AdminAttendancePageState();
}

class _AdminAttendancePageState extends State<AdminAttendancePage> {
  String? _selectedOfficeId;
  String? _selectedStaffId;

  final _statsRepo = LeaveStatsRepository();


  String _fmtHMS(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _hmsFromSeconds(int secs) {
    final d = Duration(seconds: secs);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return '${h.toString().padLeft(2,'0')}:${m.toString().padLeft(2,'0')}:${s.toString().padLeft(2,'0')}';
  }

  bool _isHalfDayFromDocs(Map<String, dynamic>? todayDoc, List<Map<String, dynamic>> prevTwoDocs) {
    if (todayDoc == null) return false;
    final checkInTs = todayDoc['checkIn'] as Timestamp?;
    if (checkInTs == null) return false;

    final ci = checkInTs.toDate();
    final ten15 = DateTime(ci.year, ci.month, ci.day, 10, 15);
    final ten30 = DateTime(ci.year, ci.month, ci.day, 10, 30);

    if (ci.isAfter(ten30)) return true;

    if (ci.isAfter(ten15)) {
      if (prevTwoDocs.length >= 2) {
        bool prevLate1 = false;
        bool prevLate2 = false;
        final p1 = prevTwoDocs[0];
        final p2 = prevTwoDocs[1];
        final p1Ci = (p1['checkIn'] as Timestamp?)?.toDate();
        final p2Ci = (p2['checkIn'] as Timestamp?)?.toDate();
        if (p1Ci != null) {
          prevLate1 = p1Ci.isAfter(DateTime(p1Ci.year, p1Ci.month, p1Ci.day, 10, 15));
        }
        if (p2Ci != null) {
          prevLate2 = p2Ci.isAfter(DateTime(p2Ci.year, p2Ci.month, p2Ci.day, 10, 15));
        }
        if (prevLate1 && prevLate2) return true;
      }
    }

    return false;
  }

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
            prev1.checkIn!
                .toDate()
                .isAfter(DateTime(prev1.checkIn!.toDate().year, prev1.checkIn!.toDate().month, prev1.checkIn!.toDate().day, 10, 15));
        bool prevLate2 = prev2.checkIn != null &&
            prev2.checkIn!
                .toDate()
                .isAfter(DateTime(prev2.checkIn!.toDate().year, prev2.checkIn!.toDate().month, prev2.checkIn!.toDate().day, 10, 15));

        if (prevLate1 && prevLate2) return true;
      }
    }
    return false;
  }



  @override
  Widget build(BuildContext context) {
    final admin = context.watch<UserNotifier>().user;
    final role = (admin?.role ?? '').toLowerCase();
    final isSuper = role == 'superadmin';
    final adminOfficeId = admin?.officeId ?? '';


    final att = context.watch<AttendanceNotifier>();


    void _onStaffSelected(String? uid) {
      setState(() => _selectedStaffId = uid);
      if (uid != null && uid.isNotEmpty) {
        context.read<AttendanceNotifier>().start(uid);
      }
    }


    final effectiveOfficeId = isSuper ? _selectedOfficeId : adminOfficeId;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Attendance & Leaves',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'My Leaves',
            icon: const CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white24, // translucent white to match gradient
              child: Icon(Icons.list_alt_outlined, color: Colors.white, size: 18),
            ),
            onPressed: () {
              final admin = context.read<UserNotifier>().user;
              if (admin == null) return;

              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LeavesHomeScreen(
                    userId: admin.uid,
                    userName: admin.name.isNotEmpty ? admin.name : (admin.email ?? 'Admin'),
                    officeId: admin.officeId ?? '',
                  ),
                ),
              );
            },
          ),
        ],

        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [kPrimary, Color(0xFF234A7A)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              if (isSuper) ...[
                const Text('Select Office', style: TextStyle(fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 8),
                _OfficeDropdown(
                  value: _selectedOfficeId,
                  onChanged: (v) {
                    setState(() {
                      _selectedOfficeId = v;
                      _selectedStaffId = null;
                    });
                  },
                ),
                const SizedBox(height: 14),
              ] else ...[

                const Text('Office', style: TextStyle(fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 8),
                _ReadOnlyOfficeBox(officeId: adminOfficeId),
                const SizedBox(height: 14),
              ],


              const Text('Select Staff', style: TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 8),
              _StaffSearchField(
                officeId: effectiveOfficeId,
                value: _selectedStaffId,
                onChanged: _onStaffSelected,
              ),

              const SizedBox(height: 16),


              if (_selectedStaffId != null && _selectedStaffId!.isNotEmpty) ...[
                const SizedBox(height: 6),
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
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final uid = _selectedStaffId!;
                      final open = await att.hasOpenSession(uid);
                      if (open) {

                        await att.clockOut(staffUserId: uid);


                        try {

                          final now = DateTime.now();
                          final dayKey =
                              "${uid}_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
                          final todayRef = FirebaseFirestore.instance.collection('attendance').doc(dayKey);
                          final todaySnap = await todayRef.get();
                          final todayData = todaySnap.exists ? (todaySnap.data() as Map<String, dynamic>) : null;


                          final todayMidnight = DateTime(now.year, now.month, now.day);
                          final q = await FirebaseFirestore.instance
                              .collection('attendance')
                              .where('userId', isEqualTo: uid)
                              .where('date', isLessThan: Timestamp.fromDate(todayMidnight.add(const Duration(days: 1))))
                              .orderBy('date', descending: true)
                              .limit(3)
                              .get();


                          final docs = q.docs.map((d) => d.data() as Map<String, dynamic>).toList();


                          Map<String, dynamic>? docToday;
                          final List<Map<String, dynamic>> previousDocs = [];
                          for (var m in docs) {
                            final ts = m['date'] as Timestamp?;
                            if (ts == null) continue;
                            final dt = ts.toDate();
                            if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
                              docToday ??= m;
                            } else {
                              if (previousDocs.length < 2) previousDocs.add(m);
                            }
                          }


                          if (docToday == null && todayData != null) {
                            docToday = todayData;
                          }

                          final isHalf = _isHalfDayFromDocs(docToday, previousDocs);

                          if (isHalf && docToday != null) {
                            final alreadyApplied = (docToday['halfDayApplied'] == true);
                            if (!alreadyApplied) {

                              final checkInTs = docToday['checkIn'] as Timestamp?;
                              final applyDate = checkInTs?.toDate() ?? todayMidnight;
                              await _statsRepo.applyLateLeave(
                                uid: uid,
                                date: applyDate,
                                amount: 0.5,
                              );


                              await todayRef.update({
                                'halfDayApplied': true,
                                'halfDayAppliedAt': FieldValue.serverTimestamp(),
                              });
                            }
                          }
                        } catch (e) {

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Warning: failed to apply half-day handling: $e')),
                          );
                        }
                      } else {
                        // clock in
                        await att.clockIn(
                          staffUserId: uid,
                          officeId: effectiveOfficeId ?? '',
                          createdBy: admin?.uid ?? '',
                        );
                      }
                    },
                    icon: const Icon(Icons.access_time),
                    label: FutureBuilder<bool>(
                      future: _selectedStaffId == null ? Future.value(false) : att.hasOpenSession(_selectedStaffId!),
                      builder: (ctx, snap) {
                        final open = snap.data ?? false;
                        return Text(open ? 'Clock Out' : 'Clock In');
                      },
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                const Text('History', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),

                // History list
                Expanded(
                  child: att.loading && att.recent.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : att.recent.isEmpty
                      ? Center(child: Text('No attendance records', style: TextStyle(color: Colors.grey.shade600)))
                      : ListView.builder(
                    itemCount: att.recent.length,
                    itemBuilder: (ctx, i) {
                      final d = att.recent[i];
                      final dateStr = DateFormat('dd MMMM yyyy').format(d.date.toDate());
                      final inStr = d.checkIn != null ? DateFormat('hh:mm a').format(d.checkIn!.toDate()) : '--:--';
                      final outStr = d.checkOut != null ? DateFormat('hh:mm a').format(d.checkOut!.toDate()) : '--:--';

                      final isHalf = _isHalfDay(d, i, att.recent);

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  dateStr,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                              if (isHalf)
                                const Padding(
                                  padding: EdgeInsets.only(left: 8.0),
                                  child: Text(
                                    'Half-Day',
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Text('In: $inStr  —  Out: $outStr'),
                          trailing: Text(_hmsFromSeconds(d.totalSeconds)),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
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
        // gradient background for stat card
        gradient: const LinearGradient(
          colors: [Color(0xFF0E2A57), Color(0xFF34608F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFE5E8EF))),
            const SizedBox(width: 6),
            Text(title, style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ]),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }
}

/// SEARCHABLE STAFF SELECTOR (replaces dropdown)
class _StaffSearchField extends StatefulWidget {
  final String? officeId; // if null/empty, list all users
  final String? value;
  final ValueChanged<String?> onChanged;

  const _StaffSearchField({Key? key, required this.officeId, required this.value, required this.onChanged}) : super(key: key);

  @override
  State<_StaffSearchField> createState() => _StaffSearchFieldState();
}

class _StaffSearchFieldState extends State<_StaffSearchField> {
  String? _selectedNameCache;

  @override
  void didUpdateWidget(covariant _StaffSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If the selected uid changed externally, try to fetch name once for display
    if (widget.value != oldWidget.value) {
      if (widget.value == null) {
        setState(() => _selectedNameCache = null);
      } else {
        _loadName(widget.value!);
      }
    }
  }

  Future<void> _loadName(String uid) async {
    try {
      final snap = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (!mounted) return;
      final m = snap.data();
      final name = (m?['name'] ?? m?['email'] ?? uid).toString();
      setState(() => _selectedNameCache = name);
    } catch (_) {}
  }

  void _openSearchModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollCtrl) {
          return _StaffSearchSheet(
            officeId: widget.officeId,
            selectedUid: widget.value,
            onSelected: (uid, name) {
              widget.onChanged(uid);
              setState(() => _selectedNameCache = name);
              Navigator.of(context).pop();
            },
            scrollController: scrollCtrl,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = _selectedNameCache ?? (widget.value == null ? 'Select Staff' : 'Loading...');
    return InkWell(
      onTap: _openSearchModal,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          // soft gradient border effect
          gradient: const LinearGradient(colors: [Colors.white, Colors.white]),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
        ),
        child: Row(
          children: [
            const Icon(Icons.person_outline, color: Colors.black54),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(color: widget.value == null ? Colors.grey.shade600 : Colors.black87, fontSize: 16))),
            if (widget.value != null)
              IconButton(
                tooltip: 'Clear selection',
                onPressed: () {
                  widget.onChanged(null);
                  setState(() => _selectedNameCache = null);
                },
                icon: const Icon(Icons.clear, size: 20),
              )
            else
              const Icon(Icons.search, color: Colors.black26),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet UI that shows search box + filtered list of staff.
/// - Uses a stream of users restricted by officeId if provided, otherwise lists all.
/// - Filters client-side by name/email using a simple `.contains()` lower-case check.
class _StaffSearchSheet extends StatefulWidget {
  final String? officeId;
  final String? selectedUid;
  final void Function(String uid, String displayName) onSelected;
  final ScrollController scrollController;

  const _StaffSearchSheet({Key? key, required this.officeId, required this.selectedUid, required this.onSelected, required this.scrollController}) : super(key: key);

  @override
  State<_StaffSearchSheet> createState() => _StaffSearchSheetState();
}

class _StaffSearchSheetState extends State<_StaffSearchSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() => setState(() => _query = _searchCtrl.text.trim().toLowerCase()));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Query usersQuery = FirebaseFirestore.instance.collection('users').orderBy('name');
    if (widget.officeId != null && widget.officeId!.isNotEmpty) {
      usersQuery = usersQuery.where('officeId', isEqualTo: widget.officeId);
    }

    return Material(
      color: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      child: Padding(
        padding: EdgeInsets.only(left: 16, right: 16, top: 12, bottom: MediaQuery.of(context).viewInsets.bottom + 12),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kPrimary, Color(0xFF34608F)]),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search staff by name or email',
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: usersQuery.limit(500).snapshots(),
                builder: (ctx, snap) {
                  if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
                  if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                  final docs = snap.data!.docs;

                  final filtered = docs.where((d) {
                    if (_query.isEmpty) return true;
                    final m = d.data() as Map<String, dynamic>;
                    final name = (m['name'] ?? '').toString().toLowerCase();
                    final email = (m['email'] ?? '').toString().toLowerCase();
                    return name.contains(_query) || email.contains(_query);
                  }).toList();

                  if (filtered.isEmpty) {
                    return Center(child: Text(_query.isEmpty ? 'No users found' : 'No users match "$_query"'));
                  }

                  return ListView.separated(
                    controller: widget.scrollController,
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final d = filtered[i];
                      final m = d.data() as Map<String, dynamic>;
                      final uid = d.id;
                      final name = (m['name'] ?? '').toString();
                      final email = (m['email'] ?? '').toString();
                      final subtitle = email.isNotEmpty ? email : (m['position'] ?? '').toString();

                      final selected = uid == widget.selectedUid;
                      return ListTile(
                        tileColor: selected ? Colors.grey.shade100 : null,
                        leading: CircleAvatar(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?')),
                        title: Text(name.isNotEmpty ? name : uid, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(subtitle),
                        trailing: selected ? const Icon(Icons.check, color: kPrimary) : null,
                        onTap: () => widget.onSelected(uid, name.isNotEmpty ? name : email),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfficeDropdown extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  const _OfficeDropdown({Key? key, required this.value, required this.onChanged}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('offices').orderBy('name').snapshots(),
      builder: (ctx, snap) {
        if (snap.hasError) return Text('Error loading offices: ${snap.error}');
        if (!snap.hasData) return const SizedBox(height: 56, child: Center(child: CircularProgressIndicator()));

        final items = snap.data!.docs.map((d) {
          final m = d.data() as Map<String, dynamic>;
          final officeId = (m['officeId'] ?? '').toString();
          final name = (m['name'] ?? officeId).toString();
          return DropdownMenuItem<String>(value: officeId, child: Text(name));
        }).toList();

        return DropdownButtonFormField<String>(
          isExpanded: true,
          value: value,
          hint: const Text('Select Office'),
          items: items,
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            prefixIcon: const Icon(Icons.home_outlined),
          ),
        );
      },
    );
  }
}

class _ReadOnlyOfficeBox extends StatelessWidget {
  final String officeId;
  const _ReadOnlyOfficeBox({Key? key, required this.officeId}) : super(key: key);

  Future<String> _officeName(String id) async {
    final snap = await FirebaseFirestore.instance.collection('offices').where('officeId', isEqualTo: id).limit(1).get();
    if (snap.docs.isEmpty) return id;
    final m = snap.docs.first.data() as Map<String, dynamic>;
    return (m['name'] ?? id).toString();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _officeName(officeId),
      builder: (ctx, snap) {
        final text = snap.connectionState == ConnectionState.done ? snap.data ?? officeId : 'Loading...';
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(children: [
            const Icon(Icons.home_outlined, color: Colors.black54),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 16))),
          ]),
        );
      },
    );
  }
}



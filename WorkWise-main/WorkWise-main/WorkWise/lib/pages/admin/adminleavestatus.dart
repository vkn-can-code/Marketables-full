// lib/pages/admin_leave_status.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../state/leave_stats_notifier.dart';
import '../../state/user_notifier.dart';

const kPrimary = Color(0xFF0E2A57);
const kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const kSurface = Color(0xFFF6F7FB);

class AdminLeaveStatusScreen extends StatefulWidget {
  final String role; // 'admin' | 'superadmin'
  final String? adminOfficeId;

  const AdminLeaveStatusScreen({
    super.key,
    required this.role,
    this.adminOfficeId,
  });

  @override
  State<AdminLeaveStatusScreen> createState() => _AdminLeaveStatusScreenState();
}

class _AdminLeaveStatusScreenState extends State<AdminLeaveStatusScreen> {
  String? _selectedOfficeId;
  String? _selectedUserId;

  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);

  String _yyyyMM(DateTime dt) => DateFormat('yyyy-MM').format(dt);
  String get _monthKey => _yyyyMM(_month);
  String get _monthTitle => DateFormat('MMMM yyyy').format(_month);

  @override
  void initState() {
    super.initState();
    // For admins, office is fixed; for superadmin default to "all offices" (null/empty)
    if (widget.role != 'superadmin') {
      _selectedOfficeId = widget.adminOfficeId ?? '';
    } else {
      _selectedOfficeId = null; // means "all offices" in the staff picker
    }
  }

  void _maybeStartStats() {
    final uid = _selectedUserId;
    if (uid == null || uid.isEmpty) return;
    context.read<LeaveStatsNotifier>().start(uid, _monthKey);
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta, 1);
    });
    _maybeStartStats();
  }

  @override
  Widget build(BuildContext context) {
    final statsState = context.watch<LeaveStatsNotifier>();
    final loggedIn = context.watch<UserNotifier>().user;

    final loggedInOfficeId = loggedIn?.officeId ?? '';
    final roleLower = widget.role.toLowerCase();
    final isSuper = roleLower == 'superadmin';

    // For admins, we trust the passed adminOfficeId, else fall back to user doc
    final adminOfficeId = widget.adminOfficeId ?? loggedInOfficeId;

    // Effective office used to filter staff list
    final effectiveOfficeId = isSuper ? _selectedOfficeId : adminOfficeId;

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text(
          'Employee Leave Status',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [kPrimary, kPrimaryDark],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==== OFFICE SELECTION ====
            if (isSuper) ...[
              const Text('Select Office', style: TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 8),
              _OfficeDropdown(
                value: _selectedOfficeId,
                onChanged: (v) {
                  setState(() {
                    _selectedOfficeId = v;
                    _selectedUserId = null; // reset staff when office changes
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

            // ==== STAFF SELECTION (SEARCHABLE) ====
            const Text('Select Staff', style: TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 8),
            _StaffSearchField(
              officeId: effectiveOfficeId,
              value: _selectedUserId,
              onChanged: (uid) {
                setState(() => _selectedUserId = uid);
                _maybeStartStats();
              },
            ),

            const SizedBox(height: 16),

            // ==== MONTH HEADER ====
            _monthHeader(),
            const SizedBox(height: 16),

            // ==== STATS AREA ====
            Expanded(child: _buildStatsArea(statsState)),
          ],
        ),
      ),
    );
  }

  // --- HEADER SECTION --------------------------------------------------------

  Widget _monthHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [kPrimary.withOpacity(0.08), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Month',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: Colors.black87,
              ),
            ),
          ),
          _MonthPicker(
            title: _monthTitle,
            onPrev: () => _changeMonth(-1),
            onNext: () => _changeMonth(1),
          ),
        ],
      ),
    );
  }

  // --- STATS AREA ------------------------------------------------------------

  Widget _buildStatsArea(LeaveStatsNotifier statsState) {
    if (_selectedUserId == null || _selectedUserId!.isEmpty) {
      return const Center(
        child: Text(
          'Select a staff to view status',
          style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w500),
        ),
      );
    }

    final s = statsState.stats;
    if (s == null) {
      return const Center(child: CircularProgressIndicator(color: kPrimary));
    }

    return ListView(
      children: [
        _statTile(
          'Casual Leave (Paid)',
          s.clPaid.toStringAsFixed(1),
        ),
        _statTile(
          'Casual Leave (Unpaid)',
          s.clUnpaid.toStringAsFixed(1),
        ),

        _statTile(
          'Medical Leave (Paid)',
          s.mlPaid.toStringAsFixed(1),
        ),
        _statTile(
          'Medical Leave (Unpaid)',
          s.mlUnpaid.toStringAsFixed(1),
        ),

        _statTile(
          'Late Leaves (½ days)',
          s.lateLeaves.toStringAsFixed(1),
        ),

        _statTile(
          'Total Unpaid Leaves',
          s.totalUnpaid.toStringAsFixed(1),
        ),
      ],
    );

  }

  // --- UI HELPERS ------------------------------------------------------------

  Widget _statTile(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [kPrimary.withOpacity(0.08), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w500)),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: kPrimaryDark,
            ),
          ),
        ],
      ),
    );
  }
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
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [kPrimary.withOpacity(0.15), kPrimaryDark.withOpacity(0.15)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrev,
            icon: const Icon(Icons.chevron_left, color: kPrimary),
          ),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, color: kPrimaryDark)),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right, color: kPrimary),
          ),
        ],
      ),
    );
  }
}

/// ================== SHARED WIDGETS (copied from AdminAttendancePage) ==================

/// SEARCHABLE STAFF SELECTOR (replaces dropdown)
class _StaffSearchField extends StatefulWidget {
  final String? officeId; // if null/empty, list all users
  final String? value;
  final ValueChanged<String?> onChanged;

  const _StaffSearchField({
    Key? key,
    required this.officeId,
    required this.value,
    required this.onChanged,
  }) : super(key: key);

  @override
  State<_StaffSearchField> createState() => _StaffSearchFieldState();
}

class _StaffSearchFieldState extends State<_StaffSearchField> {
  String? _selectedNameCache;

  @override
  void didUpdateWidget(covariant _StaffSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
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
      final snap =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();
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
    final label =
        _selectedNameCache ?? (widget.value == null ? 'Select Staff' : 'Loading...');
    return InkWell(
      onTap: _openSearchModal,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Colors.white, Colors.white]),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 6,
            )
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.person_outline, color: Colors.black54),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: widget.value == null
                      ? Colors.grey.shade600
                      : Colors.black87,
                  fontSize: 16,
                ),
              ),
            ),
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
class _StaffSearchSheet extends StatefulWidget {
  final String? officeId;
  final String? selectedUid;
  final void Function(String uid, String displayName) onSelected;
  final ScrollController scrollController;

  const _StaffSearchSheet({
    Key? key,
    required this.officeId,
    required this.selectedUid,
    required this.onSelected,
    required this.scrollController,
  }) : super(key: key);

  @override
  State<_StaffSearchSheet> createState() => _StaffSearchSheetState();
}

class _StaffSearchSheetState extends State<_StaffSearchSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(
          () => setState(() => _query = _searchCtrl.text.trim().toLowerCase()),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Query usersQuery =
    FirebaseFirestore.instance.collection('users').orderBy('name');
    if (widget.officeId != null && widget.officeId!.isNotEmpty) {
      usersQuery = usersQuery.where('officeId', isEqualTo: widget.officeId);
    }

    return Material(
      color: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 12,
        ),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kPrimary, Color(0xFF34608F)],
                ),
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
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: usersQuery.limit(500).snapshots(),
                builder: (ctx, snap) {
                  if (snap.hasError) {
                    return Center(child: Text('Error: ${snap.error}'));
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snap.data!.docs;

                  final filtered = docs.where((d) {
                    if (_query.isEmpty) return true;
                    final m = d.data() as Map<String, dynamic>;
                    final name =
                    (m['name'] ?? '').toString().toLowerCase();
                    final email =
                    (m['email'] ?? '').toString().toLowerCase();
                    return name.contains(_query) || email.contains(_query);
                  }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(
                        _query.isEmpty
                            ? 'No users found'
                            : 'No users match "$_query"',
                      ),
                    );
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
                      final subtitle =
                      email.isNotEmpty ? email : (m['position'] ?? '').toString();

                      final selected = uid == widget.selectedUid;
                      return ListTile(
                        tileColor: selected ? Colors.grey.shade100 : null,
                        leading: CircleAvatar(
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : '?',
                          ),
                        ),
                        title: Text(
                          name.isNotEmpty ? name : uid,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(subtitle),
                        trailing:
                        selected ? const Icon(Icons.check, color: kPrimary) : null,
                        onTap: () =>
                            widget.onSelected(uid, name.isNotEmpty ? name : email),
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

  const _OfficeDropdown({
    Key? key,
    required this.value,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('offices')
          .orderBy('name')
          .snapshots(),
      builder: (ctx, snap) {
        if (snap.hasError) {
          return Text('Error loading offices: ${snap.error}');
        }
        if (!snap.hasData) {
          return const SizedBox(
            height: 56,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final items = snap.data!.docs.map((d) {
          final m = d.data() as Map<String, dynamic>;
          final officeId = (m['officeId'] ?? '').toString();
          final name = (m['name'] ?? officeId).toString();
          return DropdownMenuItem<String>(
            value: officeId,
            child: Text(name),
          );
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
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            contentPadding:
            const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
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
    final snap = await FirebaseFirestore.instance
        .collection('offices')
        .where('officeId', isEqualTo: id)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return id;
    final m = snap.docs.first.data() as Map<String, dynamic>;
    return (m['name'] ?? id).toString();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _officeName(officeId),
      builder: (ctx, snap) {
        final text = snap.connectionState == ConnectionState.done
            ? (snap.data ?? officeId)
            : 'Loading...';
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              const Icon(Icons.home_outlined, color: Colors.black54),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}



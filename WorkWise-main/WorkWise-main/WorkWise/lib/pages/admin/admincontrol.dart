// lib/pages/admincontrol.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// pages used by admin control
import '../admin/create_task.dart';
import '../admin/create_announcement.dart';
import 'users_list_screen.dart';
import 'leave_requests_screen.dart';
import '../admin/adminleavestatus.dart';
import '../admin/admin_salary_page.dart';
import '../admin/admin_notifications_page.dart';
import 'task_management_page.dart';
import 'office_page.dart';

// Use the CurrentBatchesPage (your existing page that lists batches).
// Update import path if your file is in a different folder.
import '../admin/current_batches_page.dart';

import '../../state/user_notifier.dart';

// new lively palette (from your note)
const Color kPrimary = Color.fromARGB(255, 29, 73, 145); // lively purple (reference vibe)
const Color kPrimaryDark = Color(0xFF0E2A57);

class AdminControlPage extends StatefulWidget {
  final String name;
  final String role;
  final String? officeId;

  const AdminControlPage({
    Key? key,
    required this.name,
    required this.role,
    this.officeId,
  }) : super(key: key);

  @override
  State<AdminControlPage> createState() => _AdminControlPageState();
}

class _AdminControlPageState extends State<AdminControlPage> {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;
  String? _selectedOfficeId;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.role.toLowerCase() != 'superadmin') {
      _selectedOfficeId = widget.officeId;
    }
  }

  Future<String?> _getOfficeName(String? officeId) async {
    if (officeId == null || officeId.isEmpty) return null;
    final snap = await _fs
        .collection('offices')
        .where('officeId', isEqualTo: officeId)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    final data = snap.docs.first.data() as Map<String, dynamic>;
    return (data['name'] ?? officeId).toString();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _handleAction(String label) async {
    setState(() => _loading = true);
    try {
      await Future.delayed(const Duration(milliseconds: 300));
      final officeInfo = (_selectedOfficeId ?? widget.officeId) ?? 'All';
      _showSnack('$label tapped (office: $officeInfo)');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _gradientButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    EdgeInsetsGeometry? padding,
  }) {
    final disabled = _loading;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Opacity(
        opacity: disabled ? 0.6 : 1.0,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: disabled ? null : onTap,
              child: Container(
                height: 62,
                padding: padding ?? const EdgeInsets.symmetric(horizontal: 14),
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
                      blurRadius: 12,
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
                      child: Icon(icon, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Colors.white.withOpacity(0.95)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSuper = widget.role.toLowerCase() == 'superadmin';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Branch Select',
                  style: TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 8),
              if (isSuper)
                StreamBuilder<QuerySnapshot>(
                  stream: _fs.collection('offices').orderBy('name').snapshots(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return Text('Error loading offices: ${snap.error}');
                    }
                    if (!snap.hasData) {
                      return SizedBox(
                        height: 64,
                        child: Center(
                          child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation(kPrimary)),
                        ),
                      );
                    }

                    final docs = snap.data!.docs;
                    final items = docs.map((d) {
                      final data = d.data() as Map<String, dynamic>;
                      final officeIdField = (data['officeId'] ?? '').toString();
                      final officeName = (data['name'] ?? officeIdField).toString();
                      return DropdownMenuItem<String>(
                        value: officeIdField,
                        child: Text(officeName),
                      );
                    }).toList();

                    return _cardContainer(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _selectedOfficeId,
                        hint: const Text('Select Office'),
                        items: items,
                        onChanged: (val) => setState(() => _selectedOfficeId = val),
                        decoration: const InputDecoration(border: InputBorder.none),
                      ),
                    );
                  },
                )
              else
                FutureBuilder<String?>(
                  future: _getOfficeName(widget.officeId),
                  builder: (context, snap) {
                    final display = snap.connectionState ==
                        ConnectionState.waiting
                        ? 'Loading...'
                        : (snap.data ?? 'Not assigned');
                    return _cardContainer(
                      child: Row(
                        children: [
                          const Icon(Icons.home_outlined, color: Colors.black54),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(display, style: const TextStyle(fontSize: 16)),
                          ),
                        ],
                      ),
                    );
                  },
                ),

              const SizedBox(height: 18),

              // Create / Edit Users
              _gradientButton(
                icon: Icons.group_add_outlined,
                label: 'Create / Edit Users →',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => UsersListScreen(
                        currentRole: widget.role.toLowerCase(),
                        currentOfficeId: widget.officeId ?? '',
                      ),
                    ),
                  );
                },
              ),

              _gradientButton(
                icon: Icons.check_box,
                label: 'Task Management →',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AdminTaskManagementPage(
                        role: widget.role,
                        officeId: widget.officeId,
                      ),
                    ),
                  );
                },
              ),

              _gradientButton(
                icon: Icons.access_time,
                label: 'Employee Leave Stats →',
                onTap: () {
                  final user = context.read<UserNotifier>().user;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminLeaveStatusScreen(
                        role: (user?.role ?? '').toLowerCase(),
                        adminOfficeId: user?.officeId,
                      ),
                    ),
                  );
                },
              ),

              _gradientButton(
                icon: Icons.payments,
                label: 'Salary Manager →',
                onTap: () {
                  final u = context.read<UserNotifier>().user;
                  final role = (u?.role ?? '').toLowerCase();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AdminSalaryPage(
                        role: role,
                        officeId: u?.officeId,
                      ),
                    ),
                  );
                },
              ),

              _gradientButton(
                icon: Icons.inbox,
                label: 'Leave Requests →',
                onTap: () {
                  final isSuper = widget.role.toLowerCase() == 'superadmin';
                  final String officeIdForAdmin = widget.officeId ?? '';
                  final String? saFilter = isSuper ? _selectedOfficeId : null;

                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LeaveRequestsScreen(
                        role: widget.role,
                        officeId: officeIdForAdmin,
                        selectedOfficeForSA: saFilter,
                      ),
                    ),
                  );
                },
              ),

              _gradientButton(
                icon: Icons.class_rounded,
                label: 'Batch Manager →',
                onTap: () {
                  final isSuper = widget.role.toLowerCase() == 'superadmin';
                  final String officeIdForAdmin = widget.officeId ?? '';
                  final String? saFilter = isSuper ? _selectedOfficeId : null;

                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          CurrentBatchesPage(officeId: saFilter ?? officeIdForAdmin),
                    ),
                  );
                },
              ),

              _gradientButton(
                icon: Icons.calendar_today,
                label: 'Announcements →',
                onTap: () async {
                  final officeForPublish =
                      _selectedOfficeId ?? widget.officeId ?? 'all';
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CreateAnnouncementPage(officeId: officeForPublish),
                    ),
                  );
                  if (result == true) {
                    _showSnack('Announcement published');
                  }
                },
              ),


// ⭐ SUPERADMIN-ONLY: CREATE OFFICES
              if (isSuper)
                _gradientButton(
                  icon: Icons.home_work_outlined,
                  label: 'Create Offices →',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OfficePage(),
                      ),
                    );
                  },
                ),


              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

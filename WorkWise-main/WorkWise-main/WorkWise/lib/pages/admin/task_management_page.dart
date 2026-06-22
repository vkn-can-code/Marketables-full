// lib/pages/admin_task_management.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:workwise/pages/admin/task_status_page.dart';
import '../../state/user_notifier.dart';
import '../admin/create_task.dart';
import 'select_employee_type.dart';

// lively purple + dark combo (same as dashboard)
const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);

class AdminTaskManagementPage extends StatelessWidget {
  final String role; // 'admin' | 'superadmin'
  final String? officeId;

  const AdminTaskManagementPage({
    Key? key,
    required this.role,
    this.officeId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final userNotifier = context.watch<UserNotifier?>();
    final createdBy = userNotifier?.user?.uid ?? '';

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
          'Task Management',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _GradientTile(
              icon: Icons.check_box,
              title: 'Create Tasks',
              onTap: () {
                if (createdBy.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please sign in to create tasks.')),
                  );
                  return;
                }
                final officeForTask =
                (officeId != null && officeId!.isNotEmpty) ? officeId! : 'all';
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SelectEmployeeTypePage(
                      officeId: officeForTask,
                      createdBy: createdBy,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            _GradientTile(
              icon: Icons.approval,
              title: 'Task Status',
              onTap: () {
                final navRole = role.toLowerCase();

                if (navRole != 'superadmin' && (officeId == null || officeId!.isEmpty)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('This admin has no office assigned.')),
                  );
                  return;
                }

                final String officeForNav =
                (navRole == 'superadmin') ? 'all' : (officeId ?? '');

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TaskStatusPage(
                      role: navRole,
                      officeId: officeForNav,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _GradientTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _GradientTile({
    Key? key,
    required this.icon,
    required this.title,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(14),
      color: Colors.transparent,
      elevation: 6,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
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
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 16),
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
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
    );
  }
}

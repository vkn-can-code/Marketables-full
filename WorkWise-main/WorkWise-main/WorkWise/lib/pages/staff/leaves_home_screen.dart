// lib/screens/leaves_home_screen.dart
import 'package:flutter/material.dart';
import '../staff/apply_leave_screen.dart';
import '../staff/leave_status_screen.dart';

// same palette as the other upgraded screens
const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);

class LeavesHomeScreen extends StatelessWidget {
  final String userId;
  final String userName;
  final String officeId;

  const LeavesHomeScreen({
    super.key,
    required this.userId,
    required this.userName,
    required this.officeId,
  });

  Widget _gradientButton(
      BuildContext ctx,
      String label,
      VoidCallback onTap, {
        IconData icon = Icons.check_box,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        elevation: 6,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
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
            height: 62,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  height: 42,
                  width: 42,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Leaves',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _gradientButton(
                context,
                'Apply For Leave',
                    () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ApplyLeaveScreen(
                        userId: userId,
                        userName: userName,
                        officeId: officeId,
                      ),
                    ),
                  );
                },
                icon: Icons.edit_calendar_outlined,
              ),
              _gradientButton(
                context,
                'View Status',
                    () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LeaveStatusScreen(),
                    ),
                  );
                },
                icon: Icons.bar_chart,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

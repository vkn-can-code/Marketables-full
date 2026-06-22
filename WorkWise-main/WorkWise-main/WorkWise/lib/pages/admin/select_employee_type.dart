// lib/pages/select_employee_type.dart
import 'package:flutter/material.dart';
import '../admin/create_task.dart';

const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);
const Color kSurface = Color(0xFFF6F7FB);

class SelectEmployeeTypePage extends StatelessWidget {
  final String officeId;
  final String createdBy;
  const SelectEmployeeTypePage({super.key, required this.officeId, required this.createdBy});

  static const List<Map<String,String>> roles = [
    {'key': 'Admission Counsellor', 'label': 'Admission Counsellor'},
    {'key': 'Mentor', 'label': 'Mentors'},
    {'key': 'CRM', 'label': 'CRM Executive'},
    {'key': 'Video Editor', 'label': 'Video Editor'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Create New Task', style: TextStyle(fontWeight: FontWeight.w700)),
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
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          itemCount: roles.length,
          separatorBuilder: (_,__) => const SizedBox(height: 14),
          itemBuilder: (ctx, i) {
            final r = roles[i];
            return InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CreateTaskPage(
                      officeId: officeId,
                      createdBy: createdBy,
                      roleKey: r['key']!,
                    ),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3)),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  leading: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [kPrimary, kPrimaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [BoxShadow(color: kPrimaryDark.withOpacity(0.18), blurRadius: 6, offset: const Offset(0, 3))],
                    ),
                    child: Center(
                      child: Icon(
                        _iconForIndex(i),
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                  title: Text(
                    r['label']!,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  subtitle: const Text('Create task', style: TextStyle(color: Colors.black54)),
                  trailing: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: LinearGradient(colors: [kPrimary.withOpacity(0.95), kPrimaryDark.withOpacity(0.95)]),
                    ),
                    padding: const EdgeInsets.all(6),
                    child: const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // simple icon selection to give each role a distinct avatar
  IconData _iconForIndex(int i) {
    switch (i) {
      case 0:
        return Icons.school_outlined;
      case 1:
        return Icons.group_outlined;
      case 2:
        return Icons.headset_mic_outlined;
      case 3:
        return Icons.videocam_outlined;
      default:
        return Icons.person_outline;
    }
  }
}

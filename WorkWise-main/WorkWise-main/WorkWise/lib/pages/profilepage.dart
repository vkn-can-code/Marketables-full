// lib/profilepage.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:workwise/pages/signin.dart';

import 'package:workwise/state/user_notifier.dart';
import 'package:workwise/state/attendance_notifier.dart';
import 'package:workwise/state/leave_stats_notifier.dart';
import 'package:workwise/state/batch_notifier.dart';
import 'package:workwise/state/task_notifier.dart';

import 'package:workwise/utils/auth_storage.dart'; // << new import

const Color _kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color _kPrimaryDark = Color(0xFF0E2A57);
const Color _kCard = Color(0xFFF7F7FB);
const Color _kText = Color(0xFF1B1C20);
const Color _kSubtle = Color(0xFF8B8E98);

class ProfilePage extends StatefulWidget {
  const ProfilePage({Key? key}) : super(key: key);

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // Cache futures by officeId so repeated calls reuse the same future/result.
  final Map<String, Future<String>> _officeNameCache = {};

  /// Resolve display name for an office...
  Future<String> _resolveOfficeDisplay({required String officeId, required String? userOfficeName}) {
    // prefer a user-supplied office name if available
    if (userOfficeName != null && userOfficeName.trim().isNotEmpty) {
      return Future.value(userOfficeName.trim());
    }
    if (officeId.isEmpty) return Future.value('');

    // reuse cached future if present
    if (_officeNameCache.containsKey(officeId)) return _officeNameCache[officeId]!;

    final fut = FirebaseFirestore.instance.collection('offices').doc(officeId).get().then((doc) {
      if (!doc.exists) return officeId;
      final d = doc.data() ?? <String, dynamic>{};
      final name = (d['name'] ?? d['officeName'] ?? d['title'] ?? d['displayName'] ?? '').toString().trim();
      if (name.isNotEmpty) return name;
      return officeId;
    }).catchError((e) {
      return officeId;
    });

    _officeNameCache[officeId] = fut;
    return fut;
  }

  Future<void> _logout() async {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will be signed out of this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')),
        ],
      ),
    );
    if (confirm != true) return;

    // Stop providers / listeners started on sign-in
    try {
      await context.read<UserNotifier>().stop();
    } catch (_) {}
    try {
      await context.read<AttendanceNotifier>().stop();
    } catch (_) {}
    try {
      context.read<LeaveStatsNotifier>().stop();

    } catch (_) {}
    try {
      await context.read<BatchNotifier>().stop();
    } catch (_) {}
    try {
      await context.read<TaskNotifier>().stop();
    } catch (_) {}

    // Clear secure storage keys used for auto sign-in via AuthStorage
    try {
      await AuthStorage.clear();
    } catch (e) {
      debugPrint('Failed to clear secure storage during logout: $e');
    }

    if (!mounted) return;

    // Navigate back to login and remove all previous routes
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }


  // ... rest of file unchanged (rendering, etc) ...
  @override
  Widget build(BuildContext context) {
    final userNotifier = context.watch<UserNotifier>();
    final u = userNotifier.user;
    final uid = u?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              color: Colors.white,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Text(
                      'Profile',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout, color: Colors.black54),
                    onPressed: _logout,
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: uid == null
                  ? const Center(child: CircularProgressIndicator())
                  : _buildFromNotifier(userNotifier),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFromNotifier(UserNotifier userNotifier) {
    final u = userNotifier.user;
    if (u == null) return const Center(child: Text('User not loaded'));

    // use model fields...
    final name = (u.name ?? '').toString();
    final position = (u.position ?? u.role ?? '—').toString();
    final officeId = (u.officeId ?? '').toString();
    final userOfficeName = (u.office ?? '').toString();
    final photoUrl = (u.profilePic ?? '').toString();
    final employmentStatus = (u.status ?? '—').toString();
    final mid = (u.mid ?? '').toString();
    final email = (u.email ?? '').toString();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Profile card (unchanged)...
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Color(0x12000000), blurRadius: 10, offset: Offset(0, 6))
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // avatar
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _kCard,
                          image: photoUrl.isNotEmpty ? DecorationImage(image: NetworkImage(photoUrl), fit: BoxFit.cover) : null,
                          boxShadow: const [
                            BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 4))
                          ],
                        ),
                        child: photoUrl.isEmpty ? const Center(child: Icon(Icons.person, size: 44, color: Colors.black38)) : null,
                      ),
                      const SizedBox(width: 16),
                      // name + position
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name.isEmpty ? 'Unnamed' : name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _kText)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.work_outline, size: 14, color: _kSubtle),
                                const SizedBox(width: 6),
                                Flexible(child: Text(position, style: const TextStyle(color: _kSubtle))),
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Office row: resolve display name via helper (uses cached future)
                            FutureBuilder<String>(
                              future: _resolveOfficeDisplay(officeId: officeId, userOfficeName: userOfficeName),
                              builder: (ctx, snapOffice) {
                                final officeText = (snapOffice.connectionState == ConnectionState.done && snapOffice.hasData)
                                    ? (snapOffice.data!.isEmpty ? 'Not assigned' : snapOffice.data!)
                                    : (userOfficeName.isNotEmpty ? userOfficeName : (officeId.isEmpty ? 'Not assigned' : officeId));
                                return Row(children: [
                                  const Icon(Icons.location_on_outlined, size: 14, color: _kSubtle),
                                  const SizedBox(width: 6),
                                  Flexible(child: Text('Office: $officeText', style: const TextStyle(color: _kSubtle))),
                                ]);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _logout,
                          icon: const Icon(Icons.logout_outlined, size: 18),
                          label: const Text('Sign Out'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Info card (unchanged)...
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 6))
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  _infoRow(icon: Icons.person_outline, label: 'Full name', value: name),
                  const SizedBox(height: 12),
                  _infoRow(icon: Icons.badge_outlined, label: 'Position', value: position),
                  const SizedBox(height: 12),
                  _infoRow(icon: Icons.work_outline, label: 'Employment status', value: employmentStatus),
                  const SizedBox(height: 12),
                  FutureBuilder<String>(
                    future: _resolveOfficeDisplay(officeId: officeId, userOfficeName: userOfficeName),
                    builder: (ctx, snapOffice) {
                      final officeValue = (snapOffice.connectionState == ConnectionState.done && snapOffice.hasData)
                          ? (snapOffice.data!.isEmpty ? '—' : snapOffice.data!)
                          : (userOfficeName.isNotEmpty ? userOfficeName : (officeId.isEmpty ? 'Not assigned' : officeId));
                      return Column(children: [
                        const SizedBox(height: 12),
                        _infoRow(icon: Icons.location_city_outlined, label: 'Office', value: officeValue),
                      ]);
                    },
                  ),
                  const SizedBox(height: 12),
                  _infoRow(icon: Icons.confirmation_number_outlined, label: 'Marketable id', value: mid.isEmpty ? '—' : mid),
                  const SizedBox(height: 12),
                  _infoRow(icon: Icons.email_outlined, label: 'Email', value: email.isEmpty ? '—' : email),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _infoRow({required IconData icon, required String label, required String value}) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, size: 18, color: _kPrimaryDark),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 13, color: _kSubtle)),
            const SizedBox(height: 4),
            Text(value.isEmpty ? '—' : value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ]),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _officeNameCache.clear();
    super.dispose();
  }
}



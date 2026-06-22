// lib/pages/login_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'package:workwise/state/attendance_notifier.dart';
import 'package:workwise/state/user_notifier.dart';

import 'package:workwise/pages/admin/admindashboard.dart';
import 'package:workwise/pages/staff/staffdashboard.dart';

import 'package:workwise/utils/auth_storage.dart';
import 'package:workwise/services/push_service.dart';

const Color _kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color _kPrimaryDark = Color(0xFF0E2A57);

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameCtrl = TextEditingController(); // queried as email
  final _passCtrl = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _tryAutoSignIn();
  }

  /* ---------------- VALIDATION HELPERS ---------------- */

  bool _isValidUsername(String v) {
    final regex = RegExp(r'^[a-z][a-z0-9._]{3,19}$');
    return regex.hasMatch(v);
  }

  bool _isStrongPassword(String v) {
    if (v.length < 8) return false;
    if (!RegExp(r'[A-Z]').hasMatch(v)) return false;
    if (!RegExp(r'[a-z]').hasMatch(v)) return false;
    if (!RegExp(r'[0-9]').hasMatch(v)) return false;
    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(v)) return false;
    return true;
  }

  /* ---------------- APPROVAL CHECK ---------------- */

  bool _isApproved(Map<String, dynamic> userData) {
    final bool? approvedFlag = userData['approved'] as bool?;
    final String status =
    (userData['status'] ?? '').toString().toLowerCase().trim();

    if (approvedFlag == false) return false;
    if (status == 'pending' ||
        status == 'awaiting' ||
        status == 'not_approved' ||
        status == 'inactive') {
      return false;
    }
    return true;
  }

  /* ---------------- AUTO SIGN IN ---------------- */

  Future<void> _tryAutoSignIn() async {
    try {
      final stored = await AuthStorage.readAuth();
      if (stored == null) return;

      if (!mounted) return;
      setState(() => _loading = true);

      final doc =
      await _firestore.collection('users').doc(stored.uid).get();

      if (!doc.exists) {
        await AuthStorage.clear();
        return;
      }

      final userData = doc.data() as Map<String, dynamic>;

      if (!_isApproved(userData)) {
        await AuthStorage.clear();
        _snack('Your account is pending admin approval.');
        return;
      }

      final role = (userData['role'] ?? '').toString().toLowerCase();
      final officeRaw =
      (userData['officeId'] ?? userData['office'] ?? '').toString();
      final officeId = officeRaw.isEmpty ? null : officeRaw;

      final displayName =
      (userData['name'] ?? '').toString().trim().isNotEmpty
          ? userData['name']
          : stored.displayName ?? stored.uid;

      try {
        await pushService.registerAndSubscribe(officeId ?? 'all');
      } catch (_) {}

      context.read<UserNotifier>().startListening(stored.uid);
      context.read<AttendanceNotifier>().start(stored.uid);

      _navigate(role, displayName, officeId);
    } catch (e) {
      debugPrint('Auto sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /* ---------------- SIGN IN ---------------- */

  Future<void> _handleSignIn() async {
    final username = _usernameCtrl.text.trim().toLowerCase();
    final pass = _passCtrl.text;

    if (username.isEmpty || pass.isEmpty) {
      _snack('Enter username & password');
      return;
    }

    setState(() => _loading = true);

    try {
      final query = await _firestore
          .collection('users')
          .where('email', isEqualTo: username)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        _snack('Invalid username or password');
        return;
      }

      final userDoc = query.docs.first;
      final userData = userDoc.data();
      final uid = userDoc.id;

      final role = (userData['role'] ?? '').toString().toLowerCase();

      if (role != 'superadmin') {
        if (!_isValidUsername(username)) {
          _snack('Invalid username format');
          return;
        }

        if (!_isStrongPassword(pass)) {
          _snack('Weak password');
          return;
        }
      }

      if (userData['password'] != pass) {
        _snack('Invalid username or password');
        return;
      }

      if (!_isApproved(userData)) {
        _snack('Your account is pending admin approval.');
        return;
      }

      context.read<UserNotifier>().startListening(uid);
      context.read<AttendanceNotifier>().start(uid);

      final officeRaw =
      (userData['officeId'] ?? userData['office'] ?? '').toString();
      final officeId = officeRaw.isEmpty ? null : officeRaw;

      try {
        await pushService.registerAndSubscribe(officeId ?? 'all');
      } catch (_) {}

      final displayName =
      (userData['name'] ?? '').toString().trim().isNotEmpty
          ? userData['name']
          : username;

      await AuthStorage.storeAuth(
        uid: uid,
        role: role,
        officeId: officeId,
        displayName: displayName,
      );

      _navigate(role, displayName, officeId);
    } catch (e) {
      _snack('Login failed');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _bypassLogin(String role) async {
    final uid = 'bypass_$role';
    final displayName = 'Bypass ${role.toUpperCase()}';
    final officeId = 'office_1';

    await AuthStorage.storeAuth(
      uid: uid,
      role: role,
      officeId: officeId,
      displayName: displayName,
    );

    try {
      if (mounted) {
        context.read<UserNotifier>().startListening(uid);
        context.read<AttendanceNotifier>().start(uid);
      }
    } catch (e) {
      debugPrint('Bypass error: $e');
    }

    _navigate(role, displayName, officeId);
  }

  void _navigate(String role, String name, String? officeId) {
    if (!mounted) return;

    if (role == 'admin' || role == 'superadmin') {
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) =>
              AdminDashboard(name: name, role: role, officeId: officeId),
        ),
            (_) => false,
      );
    } else {
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) =>
              StaffDashboard(name: name, officeId: officeId),
        ),
            (_) => false,
      );
    }
  }

  void _snack(String m) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  /* ---------------- UI ---------------- */

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final contentWidth = screenWidth > 420 ? 420.0 : screenWidth * 0.9;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: contentWidth),
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  Image.asset(
                    "assets/images/logo_blue.jpg",
                    height: 100,
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    "Welcome to Marketable!",
                    style:
                    TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Sign in to manage your tasks",
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 30),
                  TextField(
                    controller: _usernameCtrl,
                    decoration: _input("Username", Icons.person_outline),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: _input("Password", Icons.lock_outline),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_kPrimary, _kPrimaryDark],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ElevatedButton(
                      onPressed: _loading ? null : _handleSignIn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding:
                        const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _loading
                          ? const CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white)
                          : const Text(
                        "Sign In →",
                        style: TextStyle(
                            color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text(
                    "Bypass Login (Debug)",
                    style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: () => _bypassLogin('admin'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Admin'),
                      ),
                      ElevatedButton(
                        onPressed: () => _bypassLogin('staff'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Staff'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _input(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: const Color(0xFFF5F6FA),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
    );
  }
}

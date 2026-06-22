// lib/pages/signup.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import '../../models/app_user.dart';
import '../../services/createuser_repository.dart';

const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);

class SignupScreen extends StatefulWidget {
  final String? initialOfficeId;
  const SignupScreen({super.key, this.initialOfficeId});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _repo = UserRepository();
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController(); // USED AS USERNAME (DO NOT RENAME)
  final _passwordCtrl = TextEditingController();
  final _midCtrl = TextEditingController();

  List<Map<String, String>> _offices = [];
  String? _officeId;
  String? _officeName;

  bool _saving = false;
  bool _emailExists = false; // username exists
  bool _midExists = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _loadOffices();
    _emailCtrl.addListener(_checkUsernameDuplicate);
    _midCtrl.addListener(_checkMidDuplicate);

    if (widget.initialOfficeId != null) {
      _officeId = widget.initialOfficeId;
    }

    _generateAndSetUniqueMid();
  }

  @override
  void dispose() {
    _emailCtrl.removeListener(_checkUsernameDuplicate);
    _midCtrl.removeListener(_checkMidDuplicate);
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _midCtrl.dispose();
    super.dispose();
  }

  /* ------------------- VALIDATORS ------------------- */

  bool _isValidUsername(String v) {
    final regex = RegExp(r'^[a-z][a-z0-9._]{3,19}$');
    return regex.hasMatch(v);
  }

  String? _passwordValidator(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    if (v.length < 8) return 'Minimum 8 characters';
    if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Add an uppercase letter';
    if (!RegExp(r'[a-z]').hasMatch(v)) return 'Add a lowercase letter';
    if (!RegExp(r'[0-9]').hasMatch(v)) return 'Add a number';
    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(v)) {
      return 'Add a special character';
    }
    return null;
  }

  /* ------------------- LOAD DATA ------------------- */

  Future<void> _loadOffices() async {
    final list = await _repo.listOffices();
    if (!mounted) return;
    setState(() {
      _offices = list;
      if (_officeId != null && _officeName == null) {
        final match =
        _offices.firstWhere((o) => o['id'] == _officeId, orElse: () => {});
        _officeName = match['name'] ?? _officeId;
      }
    });
  }

  /* ------------------- MID GENERATION ------------------- */

  String _generateMid() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = Random.secure();
    final code =
    List.generate(8, (_) => chars[rand.nextInt(chars.length)]).join();
    return 'MID-$code';
  }

  Future<String> _generateUniqueMid({int maxAttempts = 6}) async {
    for (int i = 0; i < maxAttempts; i++) {
      final mid = _generateMid();
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('mid', isEqualTo: mid)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return mid;
    }
    return 'MID-${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> _generateAndSetUniqueMid() async {
    final mid = await _generateUniqueMid();
    if (!mounted) return;
    setState(() {
      _midCtrl.text = mid;
      _midExists = false;
    });
  }

  /* ------------------- DUPLICATE CHECKS ------------------- */

  Future<void> _checkUsernameDuplicate() async {
    final username = _emailCtrl.text.trim().toLowerCase();
    if (username.isEmpty) {
      if (mounted) setState(() => _emailExists = false);
      return;
    }

    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: username)
          .limit(1)
          .get();

      if (!mounted) return;
      setState(() => _emailExists = snap.docs.isNotEmpty);
      if (_submitted) _formKey.currentState?.validate();
    } catch (_) {
      if (mounted) setState(() => _emailExists = false);
    }
  }

  Future<void> _checkMidDuplicate() async {
    final mid = _midCtrl.text.trim();
    if (mid.isEmpty) return;

    final snap = await FirebaseFirestore.instance
        .collection('users')
        .where('mid', isEqualTo: mid)
        .limit(1)
        .get();

    if (!mounted) return;
    setState(() => _midExists = snap.docs.isNotEmpty);
    if (_submitted) _formKey.currentState?.validate();
  }

  /* ------------------- SUBMIT ------------------- */

  Future<void> _submit() async {
    setState(() => _submitted = true);

    await _checkUsernameDuplicate();
    await _checkMidDuplicate();

    if (!_formKey.currentState!.validate()) return;
    if (_emailExists) return _showSnack('Username already exists');
    if (_midExists) return _showSnack('MID already exists');
    if (_officeId == null) return _showSnack('Please select an office');

    setState(() => _saving = true);

    try {
      final user = AppUser(
        id: '',
        email: _emailCtrl.text.trim().toLowerCase(), // USERNAME STORED HERE
        name: _nameCtrl.text.trim(),
        password: _passwordCtrl.text.trim(),
        office: _officeName ?? '',
        officeId: _officeId!,
        position: '',
        role: 'staff',
        mid: _midCtrl.text.trim(),
        status: 'pending',
      );

      final created = await _repo.createUser(user);

      await _repo.notifyAdminsForSignup(
        signupUserId: created.id,
        signupUserName: created.name,
        officeId: created.officeId,
        officeName: created.office,
      );

      if (!mounted) return;
      _showSnack('Signed up. Await admin approval.');
      Navigator.pop(context, true);
    } catch (e) {
      _showSnack('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String m) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  /* ------------------- UI ------------------- */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration:
          const BoxDecoration(gradient: LinearGradient(colors: [kPrimary, kPrimaryDark])),
        ),
        title: const Text('Sign up',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: AbsorbPointer(
        absorbing: _saving,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            autovalidateMode:
            _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
            child: Column(
              children: [
                // NAME
                TextFormField(
                  controller: _nameCtrl,
                  decoration: _input('Full Name', Icons.person),
                  validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),

                // USERNAME
                TextFormField(
                  controller: _emailCtrl,
                  decoration: _input(
                    'Username',
                    Icons.person_outline,
                    hint: 'e.g. keshav.pillai',
                    error: _submitted && _emailExists
                        ? 'Username already exists'
                        : null,
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (!_isValidUsername(v.trim().toLowerCase())) {
                      return '4–20 chars, lowercase, letters/numbers/._ only';
                    }
                    if (_emailExists) return 'Username already exists';
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // PASSWORD
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: _input('Password', Icons.lock),
                  validator: _passwordValidator,
                ),
                const SizedBox(height: 12),

                // MID
                TextFormField(
                  controller: _midCtrl,
                  readOnly: true,
                  decoration: _input(
                    'Marketable ID',
                    Icons.confirmation_number,
                    fill: Colors.grey.shade100,
                    suffix: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.copy),
                          onPressed: () {
                            Clipboard.setData(
                                ClipboardData(text: _midCtrl.text));
                            _showSnack('MID copied');
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh),
                          onPressed: _generateAndSetUniqueMid,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // OFFICE
                DropdownButtonFormField<String>(
                  value: _officeId,
                  items: _offices
                      .map((o) => DropdownMenuItem(
                    value: o['id'],
                    child: Text(o['name'] ?? ''),
                  ))
                      .toList(),
                  onChanged: (v) {
                    setState(() {
                      _officeId = v;
                      _officeName = _offices
                          .firstWhere((o) => o['id'] == v)['name'];
                    });
                  },
                  decoration: _input('Office', Icons.apartment),
                  validator: (v) =>
                  (v == null || v.isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 28),

                // BUTTON
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: kPrimary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Sign up',
                        style: TextStyle(fontSize: 16, color: Colors.white)),
                  ),
                ),
                if (_saving)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: CircularProgressIndicator(color: kPrimary),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _input(String label, IconData icon,
      {String? hint,
        String? error,
        Color? fill,
        Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: error,
      prefixIcon: Icon(icon, color: kPrimary),
      suffixIcon: suffix,
      filled: true,
      fillColor: fill ?? Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}

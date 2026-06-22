// lib/screens/user_form_screen.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart'; // for Clipboard (copy)
import '../../models/app_user.dart';
import '../../services/createuser_repository.dart';

const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);

class UserFormScreen extends StatefulWidget {
  final String currentRole;
  final String fixedOfficeIdForAdmin;
  final AppUser? editing;
  final String? initialOfficeIdForSuperAdmin;

  const UserFormScreen({
    super.key,
    required this.currentRole,
    required this.fixedOfficeIdForAdmin,
    this.editing,
    this.initialOfficeIdForSuperAdmin,
  });

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  final _repo = UserRepository();
  final _formKey = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _midCtrl = TextEditingController();

  String? _role;
  String? _status;
  String? _officeId;
  String? _officeName;
  List<Map<String, String>> _positions = [];
  String? _positionId;
  String _positionValue = '';
  List<Map<String, String>> _offices = [];
  bool _saving = false;
  bool _midExists = false;
  bool _emailExists = false;

  bool get _isEditing => widget.editing != null;
  bool get _isSA => widget.currentRole == 'superadmin';

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _loadPositions();
    _loadOffices();
    _midCtrl.addListener(_checkMidDuplicate);
    _email.addListener(_checkEmailDuplicate);

    // If creating a new user, ensure we have a generated unique MID.
    if (!_isEditing) {
      // fire-and-forget async (safe here): generate unique mid
      _generateAndSetUniqueMid();
    }

    // If editing, enforce edit permissions hierarchy after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isEditing && !_canEditTarget(widget.editing?.role)) {
        // Inform the user and pop back
        showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Permission denied'),
            content: const Text('You do not have permission to edit this user.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(c).pop();
                  Navigator.of(context).pop(false);
                },
                child: const Text('OK'),
              )
            ],
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _midCtrl.removeListener(_checkMidDuplicate);
    _email.removeListener(_checkEmailDuplicate);
    _email.dispose();
    _name.dispose();
    _password.dispose();
    _midCtrl.dispose();
    super.dispose();
  }

  void _loadInitial() {
    if (_isEditing) {
      final u = widget.editing!;
      _email.text = u.email;
      _name.text = u.name;
      _password.text = u.password;
      _midCtrl.text = u.mid;
      _role = u.role;
      _status = u.status;
      _officeId = u.officeId;
      _officeName = u.office;
      _positionValue = u.position;
    } else {
      _role = 'staff';
      _status = 'full';
      _officeId = _isSA ? widget.initialOfficeIdForSuperAdmin : widget.fixedOfficeIdForAdmin;
    }
  }

  Future<void> _loadPositions() async {
    final items = await _repo.listPositions();
    if (!mounted) return;
    setState(() {
      _positions = items;
      if (_positionValue.isNotEmpty) {
        final found = _positions.firstWhere(
              (p) => (p['name'] ?? '') == _positionValue,
          orElse: () => {},
        );
        if (found.isNotEmpty) _positionId = found['id'];
      }
    });
  }

  Future<void> _loadOffices() async {
    final offices = await _repo.listOffices();
    if (!mounted) return;
    setState(() {
      _offices = offices;
      if ((_officeName == null || _officeName!.isEmpty) && (_officeId != null)) {
        final match = _offices.firstWhere((o) => o['id'] == _officeId, orElse: () => {});
        _officeName = match['name'] ?? _officeId;
      }
    });
  }

  // Generates a random MID like: MID-4A7B9C2D
  String _generateMid() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = Random.secure();
    final code = List.generate(8, (_) => chars[rand.nextInt(chars.length)]).join();
    return 'MID-$code';
  }

  // Ensure uniqueness by checking Firestore. Retries a few times.
  Future<String> _generateUniqueMid({int maxAttempts = 6}) async {
    for (int attempt = 0; attempt < maxAttempts; attempt++) {
      final candidate = _generateMid();
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('mid', isEqualTo: candidate)
          .limit(1)
          .get();

      if (snap.docs.isEmpty) {
        return candidate;
      }
    }
    // Fallback to a timestamp-based ID if unlucky
    final fallback = 'MID-${DateTime.now().millisecondsSinceEpoch}';
    return fallback;
  }

  Future<void> _generateAndSetUniqueMid() async {
    try {
      final mid = await _generateUniqueMid();
      if (!mounted) return;
      setState(() {
        _midCtrl.text = mid;
        _midExists = false;
      });
    } catch (e) {
      // In case of any error, set a timestamp fallback MID
      if (!mounted) return;
      setState(() {
        _midCtrl.text = 'MID-${DateTime.now().millisecondsSinceEpoch}';
        _midExists = false;
      });
    }
  }

  Future<void> _checkMidDuplicate() async {
    final mid = _midCtrl.text.trim();
    if (mid.isEmpty) {
      if (mounted) setState(() => _midExists = false);
      return;
    }

    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('mid', isEqualTo: mid)
        .get();

    final alreadyExists = snapshot.docs.isNotEmpty &&
        (!_isEditing || snapshot.docs.first.id != widget.editing!.id);

    if (mounted) {
      setState(() => _midExists = alreadyExists);
      // revalidate form so validator can show error if needed
      _formKey.currentState?.validate();
    }
  }

  // New: check if email already exists in users collection
  Future<void> _checkEmailDuplicate() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      if (mounted) setState(() => _emailExists = false);
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: email)
          .get();

      final alreadyExists = snapshot.docs.isNotEmpty &&
          (!_isEditing || snapshot.docs.first.id != widget.editing!.id);

      if (mounted) {
        setState(() => _emailExists = alreadyExists);
        // re-run validators so the email field shows the latest error state
        _formKey.currentState?.validate();
      }
    } catch (e) {
      // On error, don't block the user; log or ignore
      if (mounted) setState(() => _emailExists = false);
    }
  }

  Future<void> _save() async {
    // run async duplicate checks one last time to avoid race conditions
    await _checkMidDuplicate();
    await _checkEmailDuplicate();

    // Enforce edit permission again before saving
    if (_isEditing && !_canEditTarget(widget.editing?.role)) {
      _showSnack('You are not allowed to edit this user');
      return;
    }

    if (!_formKey.currentState!.validate()) return;
    if (_midExists) {
      _showSnack('MID already exists');
      return;
    }
    if (_emailExists) {
      _showSnack('Email already exists');
      return;
    }

    setState(() => _saving = true);

    try {
      final posName = _positionValue.isNotEmpty
          ? _positionValue
          : _positions.firstWhere((p) => p['id'] == _positionId)['name'] ?? '';

      final officeNameToSave = _officeName ?? _officeId ?? '';

      // ROLE handling:
      // - Superadmin: uses chosen _role value
      // - Non-superadmin:
      //    * when editing: preserve the existing user's role (widget.editing!.role)
      //    * when creating: force 'staff' (admins can't create admins)
      final String roleToSave;
      if (_isSA) {
        roleToSave = (_role ?? 'staff');
      } else {
        if (_isEditing) {
          roleToSave = widget.editing?.role ?? 'staff';
        } else {
          roleToSave = 'staff';
        }
      }

      final user = AppUser(
        id: widget.editing?.id ?? '',
        email: _email.text.trim(),
        name: _name.text.trim(),
        password: _password.text.trim(),
        office: officeNameToSave,
        officeId: _officeId ?? '',
        position: posName,
        role: roleToSave,
        mid: _midCtrl.text.trim(),
        status: _status ?? 'full',
      );

      if (_isEditing) {
        await _repo.updateUser(user);
      } else {
        await _repo.createUser(user);
      }

      if (mounted) {
        Navigator.pop(context, true);
        _showSnack(_isEditing ? 'User updated' : 'User created');
      }
    } catch (e) {
      _showSnack('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // Permission check for delete:
  // - superadmin can delete admins and employees (but not other superadmins)
  // - admin can delete only employees (staff)
  bool _canDeleteTarget(String? targetRole) {
    if (targetRole == null) return false;
    if (_isSA) {
      return targetRole != 'superadmin';
    }
    if (widget.currentRole == 'admin') {
      return targetRole == 'staff';
    }
    return false;
  }

  // Permission check for edit: mirror the delete policy
  bool _canEditTarget(String? targetRole) {
    // Only superadmins can edit admins and employees; admins can edit only employees.
    if (targetRole == null) return false;
    if (_isSA) {
      return targetRole != 'superadmin';
    }
    if (widget.currentRole == 'admin') {
      return targetRole == 'staff';
    }
    return false;
  }

  Future<void> _confirmAndDelete() async {
    if (!_isEditing || widget.editing == null) return;
    final targetRole = widget.editing!.role;
    if (!_canDeleteTarget(targetRole)) {
      _showSnack('You are not allowed to delete this user');
      return;
    }

    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Confirm delete'),
          content: Text('Are you sure you want to delete ${widget.editing!.name}? This action cannot be undone.'),
          actions: [
            TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
          ],
        ),
    );

    if (ok != true) return;

    setState(() => _saving = true);
    try {
      await _repo.deleteUser(widget.editing!.id);
      if (mounted) {
        Navigator.pop(context, true); // return to previous screen and indicate change
        _showSnack('User deleted');
      }
    } catch (e) {
      _showSnack('Error deleting user: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final resolvedOfficeDisplay = (_officeName ?? _officeId ?? '—');

    final canEditCurrentTarget = !_isEditing || _canEditTarget(widget.editing?.role);

    // --- FIX: resolve status to null if current value isn't one of the allowed items ---
    const _allowedStatuses = ['full', 'part', 'probation'];
    final String? resolvedStatus = (_status != null && _allowedStatuses.contains(_status)) ? _status : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [kPrimary, kPrimaryDark],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
        title: Text(
          _isEditing ? 'Edit User' : 'Create User',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 20),
        ),
        foregroundColor: Colors.white,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: AbsorbPointer(
        absorbing: _saving,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _textField(_name, 'Full Name', Icons.person, validator: _req),
                const SizedBox(height: 16),
                _textField(_email, 'Username', Icons.mail, validator: _emailValidator),
                const SizedBox(height: 16),
                _textField(_password, 'Password', Icons.lock, obscure: true, validator: _req),
                const SizedBox(height: 16),
                // MID field: read-only + regenerate (only when creating)
                TextFormField(
                  controller: _midCtrl,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Marketable ID',
                    prefixIcon: Icon(Icons.confirmation_number, color: kPrimary),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    errorText: _midExists ? 'MID already exists' : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    // Show actions: copy to clipboard and, if creating, regen
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.copy),
                          tooltip: 'Copy MID',
                          onPressed: () {
                            final text = _midCtrl.text.trim();
                            if (text.isNotEmpty) {
                              Clipboard.setData(ClipboardData(text: text));
                              _showSnack('MID copied');
                            }
                          },
                        ),
                        if (!_isEditing)
                          IconButton(
                            icon: const Icon(Icons.refresh),
                            tooltip: 'Regenerate MID',
                            onPressed: () async {
                              // regenerate a new unique mid on demand
                              setState(() => _saving = true);
                              final newMid = await _generateUniqueMid();
                              if (mounted) {
                                setState(() {
                                  _midCtrl.text = newMid;
                                  _midExists = false;
                                  _saving = false;
                                });
                              }
                            },
                          ),
                      ],
                    ),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 20),
                _dropdown('Position', _positions, _positionId, Icons.work_outline, (v) {
                  setState(() {
                    _positionId = v;
                    _positionValue = _positions.firstWhere((p) => p['id'] == v)['name'] ?? '';
                  });
                }),
                const SizedBox(height: 20),
                _dropdown(
                  'Status',
                  const [
                    {'id': 'full', 'name': 'Full Time'},
                    {'id': 'part', 'name': 'Part Time'},
                    {'id': 'probation', 'name': 'Probation'}
                  ],
                  resolvedStatus,
                  Icons.access_time,
                      (v) => setState(() => _status = v),
                ),
                const SizedBox(height: 20),

                // ROLE: allow only superadmin to change it. Admins see a read-only box.
                if (_isSA)
                  _dropdown(
                    'Role',
                    const [
                      {'id': 'staff', 'name': 'Staff'},
                      {'id': 'admin', 'name': 'Admin'}
                    ],
                    _role,
                    Icons.security,
                        (v) => setState(() => _role = v),
                  )
                else
                  _readOnlyFieldBox('Role (fixed)', Icons.security, _role ?? (_isEditing ? widget.editing?.role ?? 'staff' : 'staff')),

                const SizedBox(height: 20),
                _isSA
                    ? _dropdown('Office', _offices, _officeId, Icons.apartment, (v) {
                  setState(() {
                    _officeId = v;
                    _officeName = _offices.firstWhere((o) => o['id'] == v)['name'];
                  });
                })
                    : _readOnlyFieldBox('Office (fixed)', Icons.apartment, resolvedOfficeDisplay),
                const SizedBox(height: 32),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: _gradientButton(
                        text: _isEditing ? 'Save Changes' : 'Create User',
                        icon: Icons.check,
                        onPressed: (!canEditCurrentTarget || _saving) ? null : _save,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Show delete button only when editing and current role permits deleting the target
                    if (_isEditing && _canDeleteTarget(widget.editing?.role))
                      SizedBox(
                        width: 120,
                        child: OutlinedButton.icon(
                          onPressed: _saving ? null : _confirmAndDelete,
                          icon: const Icon(Icons.delete, color: Colors.red),
                          label: const Text('Delete', style: TextStyle(color: Colors.red)),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                  ],
                ),
                if (!canEditCurrentTarget)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text('You do not have permission to edit this user.', style: TextStyle(color: Colors.red.shade700)),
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

  Widget _gradientButton({
    required String text,
    required IconData icon,
    VoidCallback? onPressed,
    double? width, // optional: pass a width to force exact width
  }) {
    const borderRadius = 16.0;
    return ConstrainedBox(
      constraints: BoxConstraints(
        // If width provided use it; otherwise make it at least 240 and allow expanding
        minWidth: width ?? 240,
        maxWidth: width ?? double.infinity,
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark]),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.white),
          label: Text(text, style: const TextStyle(fontSize: 16, color: Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            // increased horizontal padding to make it elongated-looking
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(borderRadius)),
            // remove minimum size enforced by ElevatedButton so container constraints take effect
            minimumSize: const Size(0, 0),
          ),
        ),
      ),
    );
  }

  Widget _dropdown(String label, List<Map<String, dynamic>> items, String? value,
      IconData icon, Function(String?) onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      items: items
          .map((i) => DropdownMenuItem(value: i['id'] as String?, child: Text(i['name'] ?? '')))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: kPrimary),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
      validator: _req,
    );
  }

  Widget _readOnlyFieldBox(String label, IconData icon, String value) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black54)),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Icon(icon, color: kPrimary),
            const SizedBox(width: 12),
            Expanded(child: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
          ],
        ),
      ),
    ]);
  }

  Widget _textField(TextEditingController c, String label, IconData icon,
      {bool obscure = false, String? Function(String?)? validator}) {
    return TextFormField(
      controller: c,
      obscureText: obscure,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: kPrimary),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
  String? _emailValidator(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    if (_emailExists) return 'Username already exists';
    return null;
  }
}

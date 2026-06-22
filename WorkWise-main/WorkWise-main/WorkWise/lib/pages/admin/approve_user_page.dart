// lib/pages/approve_user_page.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/app_user.dart';
import '../../services/createuser_repository.dart';

const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);

class ApproveUserPage extends StatefulWidget {
  /// Pass the full AppUser document for the pending user
  final AppUser user;

  const ApproveUserPage({super.key, required this.user});

  @override
  State<ApproveUserPage> createState() => _ApproveUserPageState();
}

class _ApproveUserPageState extends State<ApproveUserPage> {
  final _repo = UserRepository();
  bool _saving = false;

  // positions loaded from repo
  List<Map<String, String>> _positions = [];
  String? _positionId;
  String _positionValue = '';

  // status choices (match your create/edit UI)
  final Map<String, String> _statusOptions = {
    'full': 'Full Time',
    'part': 'Part Time',
    'probation': 'Probation',
  };
  String? _statusValue;

  @override
  void initState() {
    super.initState();
    _loadPositions();

    // preselect if user has position/status (defensive)
    _positionValue = widget.user.position;

    // --- FIX: only preselect status if it's one of allowed values; leave null for 'pending' ---
    const allowed = ['full', 'part', 'probation'];
    _statusValue = allowed.contains(widget.user.status) ? widget.user.status : null;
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

  Future<void> _approve() async {
    if (_positionId == null && (_positionValue == null || _positionValue.isEmpty)) {
      _showSnack('Please select a position or create one first.');
      return;
    }
    if (_statusValue == null || _statusValue!.isEmpty) {
      _showSnack('Please pick a status.');
      return;
    }

    setState(() => _saving = true);

    try {
      // Build updated user object
      final updated = widget.user.copyWith(
        position: _positionValue.isNotEmpty
            ? _positionValue
            : _positions.firstWhere((p) => p['id'] == _positionId)['name'],
        status: _statusValue,
        role: 'staff', // keep role as staff for approved users
      );

      // Update user doc in Firestore using your repo
      await _repo.updateUser(updated, positionId: _positionId);

      // Remove approvals docs referencing this signupUserId
      final approvals = FirebaseFirestore.instance.collection('approvals');
      final snapshot = await approvals.where('signupUserId', isEqualTo: widget.user.id).get();
      final batch = FirebaseFirestore.instance.batch();
      for (final d in snapshot.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();

      if (!mounted) return;
      _showSnack('User approved and updated.');
      Navigator.of(context).pop(true); // signal caller to refresh lists
    } catch (e) {
      _showSnack('Error approving user: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final u = widget.user;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [kPrimary, kPrimaryDark]),
          ),
        ),
        title: const Text('Approve Employee', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: AbsorbPointer(
        absorbing: _saving,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Basic info card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8, offset: const Offset(0, 4))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(u.email, style: const TextStyle(color: Colors.black54)),
                    const SizedBox(height: 6),
                    Text('MID: ${u.mid}', style: const TextStyle(color: Colors.black45, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Text('Office: ${u.office}', style: const TextStyle(color: Colors.black45)),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Position selector (dropdown)
              DropdownButtonFormField<String>(
                value: _positionId,
                items: _positions
                    .map((p) => DropdownMenuItem(value: p['id'], child: Text(p['name'] ?? '')))
                    .toList(),
                onChanged: (v) {
                  setState(() {
                    _positionId = v;
                    _positionValue = _positions.firstWhere((p) => p['id'] == v)['name'] ?? '';
                  });
                },
                decoration: InputDecoration(
                  labelText: 'Position',
                  prefixIcon: const Icon(Icons.work_outline, color: kPrimary),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                validator: (_) => null,
              ),

              const SizedBox(height: 20),

              // Status selector
              DropdownButtonFormField<String>(
                value: _statusValue,
                items: _statusOptions.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => _statusValue = v),
                decoration: InputDecoration(
                  labelText: 'Status',
                  prefixIcon: const Icon(Icons.access_time, color: kPrimary),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _approve,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: kPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Approve Employee', style: TextStyle(fontSize: 16, color: Colors.white)),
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
    );
  }
}

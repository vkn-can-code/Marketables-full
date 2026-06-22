import 'package:flutter/material.dart';
import '../../services/createuser_repository.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const Color kSurface = Color(0xFFF6F7FB);

class AddRolePage extends StatefulWidget {
  final UserRepository repo;

  const AddRolePage({Key? key, required this.repo}) : super(key: key);

  @override
  State<AddRolePage> createState() => _AddRolePageState();
}

class _AddRolePageState extends State<AddRolePage> {
  final _nameCtrl = TextEditingController();
  bool _saving = false;

  List<Map<String, String>> _roles = [];
  bool _loadingRoles = true;

  @override
  void initState() {
    super.initState();
    _loadRoles();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRoles() async {
    final roles = await widget.repo.listPositions();
    setState(() {
      _roles = roles;
      _loadingRoles = false;
    });
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter role name')));
      return;
    }

    setState(() => _saving = true);

    try {
      await widget.repo.createPosition(name);
      _nameCtrl.clear();
      await _loadRoles();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Role added')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _saving = false);
    }
  }

  Future<void> _deleteRole(String id) async {
    await widget.repo.deletePosition(id);
    await _loadRoles();

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Role deleted')));
  }

  InputDecoration _inp(String label,
      {String? hint, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null ? Icon(icon, color: kPrimary) : null,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.03),
          blurRadius: 8,
        )
      ],
    );
  }

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Delete Role"),
        content: const Text("Are you sure?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _deleteRole(id);
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: kPrimary,
        title: const Text(
          'Manage Roles',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700, // optional but looks nicer
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [

            /// ➕ CREATE ROLE
            Container(
              decoration: _cardDecoration(),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
                      decoration: _inp(
                        'Role name',
                        hint: 'e.g. Admission Counsellor',
                        icon: Icons.badge_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Text("Add"),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            /// 📋 ROLE LIST
            Expanded(
              child: _loadingRoles
                  ? const Center(child: CircularProgressIndicator())
                  : _roles.isEmpty
                  ? const Center(child: Text("No roles yet"))
                  : ListView.builder(
                itemCount: _roles.length,
                itemBuilder: (context, index) {
                  final role = _roles[index];

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: _cardDecoration(),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            role['name'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete,
                              color: Colors.red),
                          onPressed: () =>
                              _confirmDelete(role['id']!),
                        ),
                      ],
                    ),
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
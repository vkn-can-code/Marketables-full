// lib/pages/admin_salary_page.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../services/salary_repository.dart';
import 'manage_user_salary_page.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const Color kSurface = Color(0xFFF6F7FB);

class AdminSalaryPage extends StatefulWidget {
  final String role; // 'superadmin' | 'admin'
  final String? officeId;
  const AdminSalaryPage({super.key, required this.role, this.officeId});

  @override
  State<AdminSalaryPage> createState() => _AdminSalaryPageState();
}

class _AdminSalaryPageState extends State<AdminSalaryPage> {
  final _repo = SalaryRepository();
  String? _selectedOfficeId;

  // --- Search state ---
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  bool get _isSuperAdmin => widget.role.toLowerCase() == 'superadmin';

  @override
  void initState() {
    super.initState();
    _selectedOfficeId = _isSuperAdmin ? null : widget.officeId;

    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Salary Manager', style: TextStyle(fontWeight: FontWeight.w700)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [kPrimary, kPrimaryDark],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline, color: Colors.white),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Rule: 5% deduction per unpaid leave day.')),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isSuperAdmin)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _officeDropdown(),
            ),

          // --- Search bar (below office dropdown) ---
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search staff (name, email, role, position)',
                filled: true,
                fillColor: Colors.white,
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    // listener will update _searchQuery via setState
                  },
                )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              ),
            ),
          ),

          const SizedBox(height: 8),
          Expanded(child: _usersList()),
        ],
      ),
    );
  }

  // --- Office Dropdown -----------------------------------------------------

  Widget _officeDropdown() {
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: _repo.streamOffices(),
      builder: (ctx, snap) {
        if (snap.hasError) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: _controlBoxDecoration(),
            child: Text('Error loading offices: ${snap.error}', style: const TextStyle(color: Colors.red)),
          );
        }
        if (!snap.hasData) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: _controlBoxDecoration(),
            child: const LinearProgressIndicator(color: kPrimary),
          );
        }
        final items = <DropdownMenuItem<String?>>[
          const DropdownMenuItem<String?>(value: null, child: Text('All offices')),
          ...snap.data!.map((d) {
            final m = d.data();
            final officeId = (m['officeId'] ?? d.id).toString();
            final name = (m['name'] ?? officeId).toString();
            return DropdownMenuItem<String?>(value: officeId, child: Text(name));
          }),
        ];
        return Container(
          decoration: _controlBoxDecoration(),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: DropdownButtonFormField<String?>(
            value: _selectedOfficeId,
            decoration: _ddDecoration(Icons.apartment),
            items: items,
            onChanged: (v) => setState(() => _selectedOfficeId = v),
          ),
        );
      },
    );
  }

  // --- Users list ---------------------------------------------------------

  Widget _usersList() {
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: _repo.streamUsersByOffice(officeId: _selectedOfficeId),
      builder: (ctx, snap) {
        if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(kPrimary)));
        final docs = snap.data!;
        if (docs.isEmpty) return const Center(child: Text('No staff found.'));

        // apply client-side search filter (case-insensitive)
        final query = _searchQuery.trim().toLowerCase();
        final filtered = query.isEmpty
            ? docs
            : docs.where((d) {
          final m = d.data();
          final name = (m['name'] ?? '').toString().toLowerCase();
          final email = (m['email'] ?? '').toString().toLowerCase();
          final role = (m['role'] ?? '').toString().toLowerCase();
          final pos = (m['position'] ?? '').toString().toLowerCase();
          return name.contains(query) || email.contains(query) || role.contains(query) || pos.contains(query);
        }).toList();

        if (filtered.isEmpty) return const Center(child: Text('No staff match your search.'));

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final d = filtered[i];
            final m = d.data();
            final name = (m['name'] ?? m['email'] ?? 'Staff').toString();
            final role = (m['role'] ?? '').toString();
            final pos = (m['position'] ?? '').toString();

            return GestureDetector(
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ManageUserSalaryPage(userId: d.id, userName: name),
                ));
              },
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.white, kPrimary.withOpacity(0.03)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE8ECEF)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    )
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      boxShadow: [BoxShadow(color: kPrimaryDark.withOpacity(0.18), blurRadius: 6, offset: const Offset(0, 3))],
                    ),
                    child: const Center(child: Icon(Icons.person, color: Colors.white)),
                  ),
                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(pos.isEmpty ? role : '$pos • $role', style: const TextStyle(color: Colors.black54)),
                  trailing: const Icon(Icons.chevron_right, color: Colors.black45),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- Decorations --------------------------------------------------------

  BoxDecoration _controlBoxDecoration() {
    return BoxDecoration(
      gradient: LinearGradient(colors: [Colors.white, kPrimary.withOpacity(0.02)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 3))],
      border: Border.all(color: const Color(0xFFE8ECEF)),
    );
  }

  InputDecoration _ddDecoration(IconData icon) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: kPrimary),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: kPrimary, width: 1.2),
      ),
    );
  }
}

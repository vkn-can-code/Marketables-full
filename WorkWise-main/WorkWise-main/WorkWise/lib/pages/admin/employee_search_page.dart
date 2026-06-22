// lib/pages/employee_search_page.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum SearchField { name, email, mid }

const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);

class EmployeeSearchPage extends StatefulWidget {
  const EmployeeSearchPage({
    super.key,
    required this.onEmployeeSelected,
  });

  final void Function(String userId, Map<String, dynamic> userData)
  onEmployeeSelected;

  @override
  State<EmployeeSearchPage> createState() => _EmployeeSearchPageState();
}

class _EmployeeSearchPageState extends State<EmployeeSearchPage> {
  final TextEditingController _ctrl = TextEditingController();
  final _fs = FirebaseFirestore.instance;

  SearchField _field = SearchField.name;
  String _query = '';
  Timer? _debounce;

  // ✅ allowed statuses only
  final Set<String> _activeStatuses = {'full', 'half', 'probation'};

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_onChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.removeListener(_onChanged);
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      setState(() => _query = _ctrl.text.trim().toLowerCase());
    });
  }

  Query _baseQuery() {
    final col = _fs.collection('users');

    switch (_field) {
      case SearchField.name:
        return col.orderBy('name').limit(100);

      case SearchField.email:
        return col.orderBy('email').limit(100);

      case SearchField.mid:
        if (_query.isEmpty) return col.orderBy('name').limit(50);
        return col.where('mid', isEqualTo: _query).limit(30);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _baseQuery();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Search Employees',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 22,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: kPrimary,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    decoration: InputDecoration(
                      hintText: _hintForField(_field),
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    textInputAction: TextInputAction.search,
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<SearchField>(
                  icon: const Icon(Icons.filter_list),
                  initialValue: _field,
                  onSelected: (f) => setState(() => _field = f),
                  itemBuilder: (ctx) => [
                    _menuItem('Name', SearchField.name, _field),
                    _menuItem('Email', SearchField.email, _field),
                    _menuItem('MID', SearchField.mid, _field),
                  ],
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot<Object?>>(
              stream: query.snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }

                final docs = snap.data?.docs ?? [];

                // ✅ STEP 1: filter by ACTIVE status ONLY
                final activeDocs = docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final status =
                  (data['status'] ?? '').toString().toLowerCase().trim();
                  return _activeStatuses.contains(status);
                }).toList();

                // ✅ STEP 2: apply search filter ON ACTIVE USERS
                List<QueryDocumentSnapshot<Object?>> filteredDocs;

                if (_field == SearchField.name && _query.isNotEmpty) {
                  filteredDocs = activeDocs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final name =
                    (data['name'] ?? '').toString().toLowerCase();
                    return name.startsWith(_query);
                  }).toList();
                } else if (_field == SearchField.email && _query.isNotEmpty) {
                  filteredDocs = activeDocs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final email =
                    (data['email'] ?? '').toString().toLowerCase();
                    return email.startsWith(_query);
                  }).toList();
                } else {
                  filteredDocs = activeDocs;
                }

                if (filteredDocs.isEmpty) {
                  return const Center(child: Text('No employees found'));
                }

                return ListView.separated(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: filteredDocs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final doc = filteredDocs[index];
                    final data = doc.data() as Map<String, dynamic>;

                    return _EmployeeCard(
                      id: doc.id,
                      name: (data['name'] ?? '').toString(),
                      email: (data['email'] ?? '').toString(),
                      mid: (data['mid'] ?? '').toString(),
                      office: (data['office'] ?? '').toString(),
                      position: (data['position'] ?? '').toString(),
                      avatarUrl: (data['profilepic'] ?? '').toString(),
                      role: (data['role'] ?? '').toString(),
                      rawData: data,
                      onTap: widget.onEmployeeSelected,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<SearchField> _menuItem(
      String text,
      SearchField value,
      SearchField group,
      ) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(
            value == group
                ? Icons.radio_button_checked
                : Icons.radio_button_off,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }

  String _hintForField(SearchField f) {
    switch (f) {
      case SearchField.name:
        return 'Search by name';
      case SearchField.email:
        return 'Search by email';
      case SearchField.mid:
        return 'Search by MID';
    }
  }
}

/// 🔥 SAME CARD UI (unchanged)
class _EmployeeCard extends StatelessWidget {
  final String id;
  final String name;
  final String email;
  final String mid;
  final String office;
  final String position;
  final String avatarUrl;
  final String role;
  final Map<String, dynamic> rawData;
  final void Function(String id, Map<String, dynamic> data) onTap;

  const _EmployeeCard({
    required this.id,
    required this.name,
    required this.email,
    required this.mid,
    required this.office,
    required this.position,
    required this.avatarUrl,
    required this.role,
    required this.onTap,
    required this.rawData,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            kPrimary.withOpacity(0.12),
            kPrimaryDark.withOpacity(0.06),
          ],
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onTap(id, rawData),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        kPrimary.withOpacity(0.95),
                        kPrimaryDark.withOpacity(0.95)
                      ],
                    ),
                  ),
                  child: avatarUrl.isNotEmpty
                      ? ClipOval(
                    child: Image.network(
                      avatarUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                      const Icon(Icons.person,
                          color: Colors.white),
                    ),
                  )
                      : const Icon(Icons.person, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? '(No name)' : name,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      if (position.isNotEmpty)
                        Text(position,
                            style: const TextStyle(
                                fontSize: 13, color: Colors.black54)),
                      Text('$office • $email',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black45)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (role.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [kPrimary, kPrimaryDark]),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(role.toUpperCase(),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 12)),
                      ),
                    const SizedBox(height: 12),
                    if (mid.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text('#$mid'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

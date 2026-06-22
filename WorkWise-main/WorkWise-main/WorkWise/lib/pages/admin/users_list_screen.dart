// lib/screens/users_list_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/app_user.dart';
import '../../services/createuser_repository.dart';
import 'user_form_screen.dart';
import 'add_role_page.dart';
import 'approve_user_page.dart';

const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);

class UsersListScreen extends StatefulWidget {
  final String currentRole;
  final String currentOfficeId;

  const UsersListScreen({
    super.key,
    required this.currentRole,
    required this.currentOfficeId,
  });

  @override
  State<UsersListScreen> createState() => _UsersListScreenState();
}

class _UsersListScreenState extends State<UsersListScreen>
    with TickerProviderStateMixin {
  final _repo = UserRepository();

  String? _selectedOfficeIdForSA;
  List<Map<String, String>> _offices = [];

  Future<List<AppUser>>? _futureUsers;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  late final TabController _tabController;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _officesSub;

  final Set<String> _activeStatuses = {'full', 'half', 'probation'};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    if (widget.currentRole == 'superadmin') {
      _officesSub = FirebaseFirestore.instance
          .collection('offices')
          .orderBy('name')
          .snapshots()
          .listen((snap) {
        final list = snap.docs.map((d) {
          final m = d.data();
          return {
            'id': (m['officeId'] ?? d.id).toString(),
            'name': (m['name'] ?? d.id).toString(),
          };
        }).toList();

        if (mounted) setState(() => _offices = list);
      });
    }

    _refresh();

    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text);
    });
  }

  @override
  void dispose() {
    _officesSub?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _futureUsers = _repo.listUsers(
        requesterRole: widget.currentRole,
        requesterOfficeId: widget.currentOfficeId,
        officeFilterForSuperAdmin: _selectedOfficeIdForSA,
      );
    });
  }

  List<AppUser> _applySearch(List<AppUser> list) {
    if (_searchQuery.trim().isEmpty) return list;
    final q = _searchQuery.toLowerCase();
    return list.where((u) {
      return (u.name ?? '').toLowerCase().contains(q) ||
          (u.email ?? '').toLowerCase().contains(q) ||
          (u.position ?? '').toLowerCase().contains(q) ||
          (u.office ?? '').toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isSA = widget.currentRole == 'superadmin';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text(
          'Employees',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [kPrimary, kPrimaryDark]),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_rounded),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (_) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [

                        // 🔹 CREATE USER
                        ListTile(
                          leading: const Icon(Icons.person_add, color: kPrimary),
                          title: const Text(
                            'Create User',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          onTap: () async {
                            Navigator.pop(context);

                            final res = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UserFormScreen(
                                  currentRole: widget.currentRole,
                                  fixedOfficeIdForAdmin: widget.currentOfficeId,
                                  initialOfficeIdForSuperAdmin:
                                  _selectedOfficeIdForSA,
                                ),
                              ),
                            );

                            if (res == true) _refresh();
                          },
                        ),

                        // 🔹 CREATE ROLE (Only for Superadmin)
                        if (widget.currentRole == 'superadmin')
                          ListTile(
                            leading:
                            const Icon(Icons.badge_outlined, color: kPrimary),
                            title: const Text(
                              'Create Role',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            onTap: () async {
                              Navigator.pop(context);

                              final res = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      AddRolePage(repo: _repo),
                                ),
                              );

                              if (res == true) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Role created successfully')),
                                );
                              }
                            },
                          ),

                        const SizedBox(height: 10),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],

        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorSize: TabBarIndicatorSize.tab,

          // makes the pill breathe horizontally
          indicatorPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),

          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white24,
          ),
          tabs: const [
            Tab(text: 'All Users'),
            Tab(text: 'Pending Requests'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (isSA)
            Padding(
              padding: const EdgeInsets.all(16),
              child: DropdownButtonFormField<String>(
                decoration: _fieldDecoration('Select Office'),
                value: _selectedOfficeIdForSA,
                items: _offices
                    .map((o) => DropdownMenuItem(
                  value: o['id'],
                  child: Text(o['name']!),
                ))
                    .toList(),
                onChanged: (v) {
                  setState(() => _selectedOfficeIdForSA = v);
                  _refresh();
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search employees',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<AppUser>>(
              future: _futureUsers,
              builder: (_, snap) {
                if (!snap.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: kPrimary),
                  );
                }

                final all = snap.data!;

                final active = _applySearch(all.where((u) =>
                    _activeStatuses.contains(
                        (u.status ?? '').toLowerCase().trim())).toList());

                final pending = _applySearch(all.where((u) =>
                !_activeStatuses.contains(
                    (u.status ?? '').toLowerCase().trim())).toList());

                return TabBarView(
                  controller: _tabController,
                  children: [
                    _usersList(active, editable: true),
                    _usersList(pending, editable: false),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _usersList(List<AppUser> users, {required bool editable}) {
    if (users.isEmpty) {
      return const Center(child: Text('No users found'));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: users.length,
      itemBuilder: (_, i) {
        final u = users[i];
        return _EmployeeCard(
          name: u.name ?? '',
          email: u.email ?? '',
          mid: u.mid ?? '',
          office: u.office ?? '',
          position: u.position ?? '',
          role: u.role ?? '',
          onTap: () async {
            if (editable) {
              final res = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => UserFormScreen(
                  currentRole: widget.currentRole,
                  fixedOfficeIdForAdmin: widget.currentOfficeId,
                  editing: u,
                  initialOfficeIdForSuperAdmin: _selectedOfficeIdForSA,
                )),
              );
              if (res == true) _refresh();
            } else {
              final approved = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ApproveUserPage(user: u)),
              );
              if (approved == true) _refresh();
            }
          },
        );
      },
    );
  }

  InputDecoration _fieldDecoration(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
  );
}

/// 🔥 SAME CARD UI AS SEARCH PAGE
class _EmployeeCard extends StatelessWidget {
  final String name;
  final String email;
  final String mid;
  final String office;
  final String position;
  final String role;
  final VoidCallback onTap;

  const _EmployeeCard({
    required this.name,
    required this.email,
    required this.mid,
    required this.office,
    required this.position,
    required this.role,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [kPrimary.withOpacity(0.12), kPrimaryDark.withOpacity(0.06)],
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: kPrimary,
                child: const Icon(Icons.person, color: Colors.white),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    if (position.isNotEmpty)
                      Text(position,
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black54)),
                    Text('$office • $email',
                        style:
                        const TextStyle(fontSize: 12, color: Colors.black45)),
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
                  const SizedBox(height: 10),
                  if (mid.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('#$mid',
                          style:
                          const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

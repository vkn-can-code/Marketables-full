// lib/pages/admin_dashboard.dart  (replace your current file contents with this)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:workwise/state/user_notifier.dart';
import 'package:workwise/state/task_notifier.dart';
import 'package:workwise/models/task_model.dart';

import 'package:workwise/pages/admin/task_management_page.dart';
import 'package:workwise/pages/admin/admincontrol.dart';
import 'package:workwise/pages/staff/view_announcements.dart';
import 'package:workwise/pages/profilepage.dart';
import 'package:workwise/pages/admin/admin_attendance.dart';
import 'package:workwise/pages/admin/employee_search_page.dart';
import 'package:workwise/pages/analytics_page.dart';
import 'package:workwise/pages/staff/staff_task_manager.dart';

/// Brand palette (matches staff dashboard)
const Color kPrimary = Color.fromARGB(255, 29, 73, 145); // lively purple (reference vibe)
const Color kPrimaryDark = Color(0xFF0E2A57);
const Color kCard = Color(0xFFF7F7FB);
const Color kText = Color(0xFF1B1C20);
const Color kSubtle = Color(0xFF8B8E98);
const Color kAccent = Color(0xFF6BD3FF);

class AdminDashboard extends StatefulWidget {
  final String? name;
  final String? role;
  final String? officeId;

  const AdminDashboard({Key? key, this.name, this.role, this.officeId}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _index = 0;

  // Navigator keys for each footer tab
  final _homeKey = GlobalKey<NavigatorState>();
  final _attKey  = GlobalKey<NavigatorState>();
  final _taskKey = GlobalKey<NavigatorState>();
  final _anaKey  = GlobalKey<NavigatorState>();

  List<GlobalKey<NavigatorState>> get _tabs => [_homeKey, _attKey, _taskKey, _anaKey];

  /// Core back-button behavior:
  /// - If the current tab's navigator can pop, pop it (stay in same tab).
  /// - Else if not on Home tab, switch to Home (do not exit app).
  /// - Else (on Home and nothing to pop) consume the back (do nothing).
  Future<bool> _onWillPop() async {
    final nav = _tabs[_index].currentState;
    // If navigator exists and can pop, pop and don't allow outer pop.
    if (nav != null && nav.canPop()) {
      nav.pop();
      return false;
    }

    // If we're not on the home tab, switch to home instead of popping the whole stack.
    if (_index != 0) {
      setState(() => _index = 0);
      return false;
    }

    // We are on home and nothing to pop — consume back button (do not exit to sign-in).
    return false;
  }

  void _popToRoot(int tab) {
    final nav = _tabs[tab].currentState;
    if (nav != null) nav.popUntil((r) => r.isFirst);
  }

  void _onTap(int next) {
    if (next == _index) {
      _popToRoot(next);
    } else {
      setState(() => _index = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            _TabNav(navigatorKey: _homeKey, child: const _AdminHomeRoot()),
            _TabNav(navigatorKey: _attKey,  child: const AdminAttendancePage()),
            _TabNav(navigatorKey: _taskKey, child: const _TasksRoot()),
            _TabNav(navigatorKey: _anaKey,  child: const _AdminAnalyticsRoot()),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _index,
          selectedItemColor: kPrimaryDark,
          unselectedItemColor: Colors.grey,
          showUnselectedLabels: true,
          onTap: _onTap,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: "Home"),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_today_rounded), label: "Attendance"),
            BottomNavigationBarItem(icon: Icon(Icons.playlist_add_check_rounded), label: "Task Manager"),
            BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: "Analytics"),
          ],
        ),
      ),
    );
  }
}

class _TabNav extends StatelessWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;
  const _TabNav({required this.navigatorKey, required this.child});

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      onGenerateRoute: (settings) => MaterialPageRoute(
        builder: (_) => child,
        settings: settings,
      ),
    );
  }
}

/* -------------------- ADMIN HOME (root) -------------------- */

class _AdminHomeRoot extends StatelessWidget {
  const _AdminHomeRoot({Key? key}) : super(key: key);

  String _fmt(Timestamp? ts) {
    if (ts == null) return '';
    final d = ts.toDate();
    return "${d.day.toString().padLeft(2,'0')}-${d.month.toString().padLeft(2,'0')}-${d.year}";
  }

  Query _annQ(String role, String? officeId) {
    final base = FirebaseFirestore.instance
        .collection('announcements')
        .orderBy('createdAt', descending: true);
    return role == 'superadmin' ? base : base.where('officeId', isEqualTo: officeId ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserNotifier>().user;
    final displayName = (user?.name ?? '').isNotEmpty ? user!.name : 'User';
    final role = (user?.role ?? '').toLowerCase();
    final officeId = user?.officeId;
    final uid = user?.uid ?? '';
    final q = _annQ(role, officeId);
    final photoUrl = user?.profilePic ?? '';

    void goAdminControl() {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => AdminControlPage(name: displayName, role: role, officeId: officeId),
      ));
    }

    void goTaskManagement(){
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => AdminTaskManagementPage(role: role, officeId: officeId),
      ));
    }

    void goAnnouncements() {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ViewAnnouncementsPage(role: role, officeId: officeId),
      ));
    }

    void goAttendance() {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminAttendancePage()));
    }

    void goEmployeeSearch() {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => EmployeeSearchPage(
        onEmployeeSelected: (userId, userData) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AnalyticsPage.forEmployee(
                adminUid: uid,
                employeeUid: userId,
                employeeName: userData['name'] as String?,
              ),
            ),
          );
        },
      )));
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// Top bar
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Welcome, $displayName !",
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Color.fromARGB(255, 0, 14, 81),
                          )),
                      const SizedBox(height: 8),
                      Text(
                        role == 'superadmin' ? "Super Admin Overview" : "Admin Overview",
                        style: const TextStyle(color: kSubtle, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfilePage())),
                  child: photoUrl.isNotEmpty
                      ? CircleAvatar(radius: 25, backgroundImage: NetworkImage(photoUrl))
                      : const CircleAvatar(radius: 25, backgroundColor: kPrimary, child: Icon(Icons.person, color: Colors.white)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            /// Gradient Summary with org-wide counters for the admin's own tasks (quick glance)
            _WorkSummaryBanner(uid: uid),

            const SizedBox(height: 20),

            /// Quick actions
            // Use LayoutBuilder to compute actual available width and size children accordingly.
            LayoutBuilder(builder: (context, constraints) {
              // spacing between items
              const spacing = 12.0;
              // we want 2 columns, so total spacing per row is spacing (between two items)
              // available width inside padding = constraints.maxWidth
              final available = constraints.maxWidth;
              // compute safe item width and clamp to minimal and maximal sensible values
              final rawItemWidth = (available - spacing) / 2;
              final itemWidth = rawItemWidth.clamp(120.0, available); // min 120 so button contents fit

              return Wrap(
                spacing: spacing,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: itemWidth,
                    child: _QuickActionButton(
                      icon: Icons.dashboard_customize_rounded,
                      label: "Admin Control",
                      onTap: goAdminControl,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _QuickActionButton(
                      icon: Icons.people_alt_rounded,
                      label: "Find Employee",
                      onTap: goEmployeeSearch,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _QuickActionButton(
                      icon: Icons.calendar_today_rounded,
                      label: "Attendance",
                      onTap: goAttendance,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _QuickActionButton(
                      icon: Icons.campaign_rounded,
                      label: "Announcements",
                      onTap: goAnnouncements,
                    ),
                  ),
                ],
              );
            }),

            const SizedBox(height: 28),

            /// Today Task (admin's own tasks)
            _SectionHeader(
              title: "Today Task",
              trailing: TextButton(onPressed: goTaskManagement, child: const Text("Manage")),
            ),
            const SizedBox(height: 8),
            if (uid.isEmpty)
              const _LoadingCard()
            else
              StreamBuilder<List<TaskModel>>(
                stream: context.watch<TaskNotifier>().streamTasksForUser(uid),
                builder: (context, snap) {
                  if (snap.hasError) return _InlineError("Error loading tasks: ${snap.error}");
                  if (!snap.hasData) return const _LoadingCard();
                  final tasks = snap.data!;
                  if (tasks.isEmpty) {
                    return const _EmptyState(
                      icon: Icons.task_alt_rounded,
                      title: "No tasks for you",
                      subtitle: "All clear—nothing pending right now.",
                    );
                  }
                  final recent = tasks.take(3).toList();
                  return Column(
                    children: List.generate(
                      recent.length,
                          (i) => _TaskCard(
                        title: recent[i].title,
                        date: _fmt(recent[i].createdAt),
                        status: (recent[i].status ?? '').toString(),
                      ),
                    ),
                  );
                },
              ),

            const SizedBox(height: 28),

            /// Announcements
            const _SectionHeader(title: "Announcements"),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot>(
              stream: q.limit(3).snapshots(),
              builder: (context, snap) {
                if (snap.hasError) return _InlineError("Error loading announcements: ${snap.error}");
                if (!snap.hasData) return const _LoadingCard();
                final docs = snap.data!.docs;
                if (docs.isEmpty) {
                  return const _EmptyState(
                    icon: Icons.campaign_rounded,
                    title: "No announcements",
                    subtitle: "We’ll show them here when posted.",
                  );
                }
                return Column(
                  children: docs.map((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final title = (data['title'] ?? '').toString();
                    final ts = data['createdAt'] as Timestamp?;
                    final dt = ts?.toDate();
                    final dateStr = dt == null
                        ? ''
                        : "${dt.day.toString().padLeft(2,'0')}-${dt.month.toString().padLeft(2,'0')}-${dt.year}";
                    return _AnnouncementCard(title: title, date: dateStr);
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/* -------------------- ADMIN TASKS (placeholder root) -------------------- */

class _TasksRoot extends StatelessWidget {
  const _TasksRoot({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserNotifier>().user;
    final uid = user?.uid ?? '';
    final position = (user?.position ?? '').toString();
    final officeId = user?.officeId ?? '';
    if (uid.isEmpty || position.trim().isEmpty) {
      return const Center(child: Text('Your profile is missing position/UID.'));
    }
    return TaskManagerStaffPage(currentUserUid: uid, position: position, officeId: officeId);
  }
}

/* -------------------- ADMIN ANALYTICS (root) -------------------- */

class _AdminAnalyticsRoot extends StatelessWidget {
  const _AdminAnalyticsRoot({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final adminUid = context.select<UserNotifier, String?>((u) => u.user?.uid) ?? '';
    return EmployeeSearchPage(
      onEmployeeSelected: (userId, userData) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AnalyticsPage.forEmployee(
              adminUid: adminUid,
              employeeUid: userId,
              employeeName: userData['name'] as String?,
            ),
          ),
        );
      },
    );
  }
}

/* -------------------- Shared UI Pieces -------------------- */

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kText)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(999)),
          child: const Text("Today",
              style: TextStyle(fontSize: 12, color: kSubtle, fontWeight: FontWeight.w600)),
        ),
        const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _WorkSummaryBanner extends StatelessWidget {
  final String uid;
  const _WorkSummaryBanner({required this.uid});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [kPrimary, kPrimaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 12, offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text("My Work Summary",
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text("Today task & presence activity",
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 12),
              StreamBuilder<List<TaskModel>>(
                stream: context.read<TaskNotifier>().streamTasksForUser(uid),
                builder: (context, snap) {
                  final total = snap.data?.length ?? 0;
                  final completed = (snap.data ?? [])
                      .where((t) => (t.status ?? '').toString().toLowerCase().contains('done') ||
                      (t.status ?? '').toString().toLowerCase().contains('complete'))
                      .length;
                  final open = total - completed;

                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _StatPill(icon: Icons.task_alt_rounded, label: "Open", value: open),
                      _StatPill(icon: Icons.check_circle_rounded, label: "Done", value: completed),
                      _StatPill(icon: Icons.list_alt_rounded, label: "Total", value: total),
                    ],
                  );
                },
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Container(
            height: 56,
            width: 56,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 28),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  const _StatPill({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text("$label · $value", style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickActionButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // keep contents compact and use MainAxisSize.min to avoid expansion
    return Material(
      color: kCard,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: kPrimaryDark, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600, color: kText),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  final String title;
  final String date;
  final String status;

  const _TaskCard({required this.title, required this.date, required this.status});

  Color _statusBg(String s) {
    final v = s.toLowerCase();
    if (v.contains('high')) return const Color(0xFFFFE7E7);
    if (v.contains('done') || v.contains('complete')) return const Color(0xFFEAF7EE);
    if (v.contains('progress')) return const Color(0xFFEFF3FF);
    return const Color(0xFFF2F2F7);
  }

  Color _statusFg(String s) {
    final v = s.toLowerCase();
    if (v.contains('high')) return const Color(0xFFD93025);
    if (v.contains('done') || v.contains('complete')) return const Color(0xFF1E8E3E);
    if (v.contains('progress')) return kPrimaryDark;
    return kSubtle;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 4))],
        border: Border.all(color: const Color(0xFFEAEAF1)),
      ),
      child: ListTile(
        leading: Container(
          height: 24,
          width: 24,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: kAccent),
          child: const Icon(Icons.bolt_rounded, size: 16, color: kText),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        subtitle: Row(
          children: [
            _Chip(text: status.isEmpty ? "In Progress" : status, bg: _statusBg(status), fg: _statusFg(status)),
            const SizedBox(width: 8),
            const Icon(Icons.schedule_rounded, size: 14, color: kSubtle),
            const SizedBox(width: 4),
            Text(date, style: const TextStyle(color: kSubtle, fontSize: 12)),
          ],
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: kSubtle),
        onTap: () {},
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  final String title;
  final String date;
  const _AnnouncementCard({required this.title, required this.date});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 4))],
        border: Border.all(color: const Color(0xFFEAEAF1)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: kPrimary.withOpacity(.08), shape: BoxShape.circle),
          child: const Icon(Icons.campaign_rounded, color: kPrimaryDark, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Row(
          children: [
            const Icon(Icons.event_note_rounded, size: 14, color: kSubtle),
            const SizedBox(width: 4),
            Text(date, style: const TextStyle(color: kSubtle, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const _Chip({required this.text, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _EmptyState({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, color: kSubtle),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: kSubtle, fontSize: 12)),
            ]),
          )
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14)),
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  const _InlineError(this.message);

  @override
  Widget build(BuildContext context) {
    return Text(message, style: const TextStyle(color: Colors.red));
  }
}

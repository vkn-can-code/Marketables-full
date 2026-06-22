// lib/pages/staff_dashboard.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:workwise/state/user_notifier.dart';
import 'package:workwise/state/task_notifier.dart';
import 'package:workwise/models/task_model.dart';
import 'package:workwise/pages/staff/view_announcements.dart';
import 'package:workwise/pages/profilepage.dart';
import 'package:workwise/pages/staff/employee_attendance.dart';
import 'package:workwise/pages/staff/staff_task_manager.dart';
import 'package:workwise/pages/analytics_page.dart';

/// Brand palette
const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);
const Color kCard = Color(0xFFF7F7FB);
const Color kText = Color(0xFF1B1C20);
const Color kSubtle = Color(0xFF8B8E98);
const Color kAccent = Color(0xFF6BD3FF);

class StaffDashboard extends StatefulWidget {
  final String? name;
  final String? officeId;

  const StaffDashboard({Key? key, this.name, this.officeId}) : super(key: key);

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  int _index = 0;

  // One unique key per tab Navigator
  final _homeKey = GlobalKey<NavigatorState>();
  final _attKey = GlobalKey<NavigatorState>();
  final _taskKey = GlobalKey<NavigatorState>();
  final _anaKey = GlobalKey<NavigatorState>();

  List<GlobalKey<NavigatorState>> get _tabs => [_homeKey, _attKey, _taskKey, _anaKey];

  /// Back button behavior:
  /// - If current tab's navigator can pop -> pop and don't exit.
  /// - Else if not on home -> switch to home and don't exit.
  /// - Else (on home, nothing to pop) -> consume back (do nothing).
  Future<bool> _onWillPop() async {
    final nav = _tabs[_index].currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
      // hide parent back action; we've popped inside the tab
      setState(() {}); // update bottom nav visibility if needed
      return false;
    }

    if (_index != 0) {
      setState(() => _index = 0);
      return false;
    }

    // On home and nothing to pop: consume back press (do not exit to sign-in)
    return false;
  }

  void _popToRoot(int tab) {
    final nav = _tabs[tab].currentState;
    if (nav != null) nav.popUntil((r) => r.isFirst);
    setState(() {}); // update bottom nav visibility after popping
  }

  void _onTap(int next) {
    if (next == _index) {
      _popToRoot(next);
    } else {
      setState(() => _index = next);
    }
  }

  /// Helper: whether top-level bottom nav should be visible.
  /// We hide the parent bottom nav when the active tab's inner navigator canPop().
  /// This prevents duplicate footers when a pushed page itself contains its own bottom bar.
  bool get _showParentBottomNav {
    final nav = _tabs[_index].currentState;
    // if navigator null -> show parent nav
    if (nav == null) return true;
    return !nav.canPop();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        // Note: children may use their own Scaffold. To prevent "double footer"
        // we hide this BottomNavigationBar when the active tab has inner routes pushed.
        body: IndexedStack(
          index: _index,
          children: [
            _TabNav(navigatorKey: _homeKey, child: const _HomeTab()),
            _TabNav(navigatorKey: _attKey, child: const EmployeeAttendancePage()),
            _TabNav(navigatorKey: _taskKey, child: const _TasksRoot()),
            _TabNav(navigatorKey: _anaKey, child: const _AnalyticsRoot()),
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
    BottomNavigationBarItem(icon: Icon(Icons.check_circle_rounded), label: "Task Manager"),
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

/* -------------------- HOME (root of Home tab) -------------------- */

class _HomeTab extends StatelessWidget {
  const _HomeTab({Key? key}) : super(key: key);

  String _formatDate(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate();
    return "${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}";
  }

  Query _announcementsQuery(String? officeId) {
    return FirebaseFirestore.instance
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .where('officeId', isEqualTo: officeId ?? '');
  }

  void _openTaskManager(
    BuildContext ctx, {
    required String uid,
    required String position,
    required String officeId,
  }) {
    if (uid.isEmpty || position.trim().isEmpty) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        const SnackBar(content: Text('Your profile is missing position/UID.')),
      );
      return;
    }
    Navigator.of(ctx).push(
      MaterialPageRoute(
        builder: (_) => TaskManagerStaffPage(
          currentUserUid: uid,
          position: position,
          officeId: officeId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserNotifier>().user;
    final displayName = user?.name ?? 'User';
    final officeId = user?.officeId ?? '';
    final photoUrl = user?.profilePic;
    final uid = user?.uid ?? '';
    final position = (user?.position ?? '').toString();
    final query = _announcementsQuery(officeId);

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
                      Text("Good day, $displayName",
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: kText,
                          )),
                      const SizedBox(height: 4),
                      const Text(
                        "Here’s your dashboard for today",
                        style: TextStyle(color: kSubtle, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProfilePage()),
                  ),
                  child: photoUrl != null && photoUrl.isNotEmpty
                      ? CircleAvatar(
                          radius: 22,
                          backgroundImage: NetworkImage(photoUrl),
                          backgroundColor: Colors.grey[200],
                        )
                      : const CircleAvatar(
                          radius: 22,
                          backgroundColor: kPrimary,
                          child: Icon(Icons.person, color: Colors.white),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            /// Gradient Summary Card
            _WorkSummaryBanner(uid: uid),

            const SizedBox(height: 20),

            /// Quick actions row
            Row(
              children: [
                Expanded(
                  child: _QuickActionButton(
                    icon: Icons.playlist_add_check_rounded,
                    label: "My Tasks",
                    onTap: () => _openTaskManager(
                      context,
                      uid: uid,
                      position: position,
                      officeId: officeId,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickActionButton(
                    icon: Icons.campaign_rounded,
                    label: "Announcements",
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ViewAnnouncementsPage(
                            role: 'staff',
                            officeId: officeId,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            /// Today Task Section
            _SectionHeader(
              title: "Today Task",
              trailing: TextButton(
                onPressed: () => _openTaskManager(
                  context,
                  uid: uid,
                  position: position,
                  officeId: officeId,
                ),
                child: const Text("View All"),
              ),
            ),
            const SizedBox(height: 8),

            if (uid.isEmpty)
              const _LoadingCard()
            else
              StreamBuilder<List<TaskModel>>(
                stream: context.watch<TaskNotifier>().streamTasksForUser(uid),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return _InlineError("Error loading tasks: ${snap.error}");
                  }
                  if (!snap.hasData) {
                    return const _LoadingCard();
                  }
                  final tasks = snap.data!;
                  if (tasks.isEmpty) {
                    return _EmptyState(
                      icon: Icons.task_alt_rounded,
                      title: "No tasks assigned",
                      subtitle: "You’re all caught up for now.",
                    );
                  }

                  // show up to 3 recent tasks
                  final recent = tasks.take(3).toList();
                  return Column(
                    children: List.generate(
                      recent.length,
                      (i) => _TaskCard(
                        title: recent[i].title,
                        date: _formatDate(recent[i].createdAt),
                        status: (recent[i].status ?? '').toString(),
                      ),
                    ),
                  );
                },
              ),

            const SizedBox(height: 28),

            /// Announcements Section
            const _SectionHeader(title: "Announcements"),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot>(
              stream: query.limit(3).snapshots(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return _InlineError("Error loading announcements: ${snap.error}");
                }
                if (!snap.hasData) {
                  return const _LoadingCard();
                }
                final docs = snap.data!.docs;
                if (docs.isEmpty) {
                  return _EmptyState(
                    icon: Icons.campaign_rounded,
                    title: "No announcements",
                    subtitle: "We’ll show them here when posted.",
                  );
                }
                return Column(
                  children: docs.map((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final title = (data['title'] ?? '').toString();
                    final ts = d.get('createdAt') as Timestamp?;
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

/* -------------------- TASKS (root of Task tab) -------------------- */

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

/* -------------------- ANALYTICS (root of Analytics tab) -------------------- */

class _AnalyticsRoot extends StatelessWidget {
  const _AnalyticsRoot({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final uid = context.select<UserNotifier, String?>((u) => u.user?.uid);
    if (uid == null || uid.isEmpty) return const Center(child: CircularProgressIndicator());
    return AnalyticsPage.forSelf(uid);
  }
}

/* -------------------- UI Pieces -------------------- */

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kText),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text("Today",
              style: TextStyle(fontSize: 12, color: kSubtle, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(width: 8),
        if (trailing != null)
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.35),
            child: Align(alignment: Alignment.centerRight, child: trailing),
          ),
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
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // left text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("My Work Summary",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    )),
                const SizedBox(height: 6),
                const Text(
                  "Today task & presence activity",
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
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
              ],
            ),
          ),
          const SizedBox(width: 8),
          // small decorative right
          Container(
            height: 56,
            width: 56,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.auto_graph_rounded, color: Colors.white, size: 28),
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
    return Material(
      color: kCard,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: kPrimaryDark),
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

  const _TaskCard({
    required this.title,
    required this.date,
    required this.status,
  });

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
    final maxDateWidth = MediaQuery.of(context).size.width * 0.35;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFEAEAF1)),
      ),
      child: ListTile(
        leading: Container(
          height: 24,
          width: 24,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: kAccent,
          ),
          child: const Icon(Icons.bolt_rounded, size: 16, color: kText),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              _Chip(text: status.isEmpty ? "In Progress" : status, bg: _statusBg(status), fg: _statusFg(status)),
              const Icon(Icons.schedule_rounded, size: 14, color: kSubtle),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxDateWidth),
                child: Text(date, style: const TextStyle(color: kSubtle, fontSize: 12), overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: kSubtle),
        onTap: () {}, // could open detail in future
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
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFEAEAF1)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: kPrimary.withOpacity(.08),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.campaign_rounded, color: kPrimaryDark, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Row(
          children: [
            const Icon(Icons.event_note_rounded, size: 14, color: kSubtle),
            const SizedBox(width: 4),
            Text(date, style: const TextStyle(color: kSubtle, fontSize: 12), overflow: TextOverflow.ellipsis),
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
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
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
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
      ),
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
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(14),
      ),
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

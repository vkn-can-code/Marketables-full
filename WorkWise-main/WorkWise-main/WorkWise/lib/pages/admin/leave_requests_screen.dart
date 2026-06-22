import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/leave_request.dart';
import '../../services/leave_repository.dart';
import 'approve_leave_screen.dart';

const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);
const Color kSurface = Color(0xFFF6F7FB);

class LeaveRequestsScreen extends StatefulWidget {
  final String role; // 'superadmin' | 'admin'
  final String officeId; // current admin office
  final String? selectedOfficeForSA; // optional filter for superadmin

  const LeaveRequestsScreen({
    super.key,
    required this.role,
    required this.officeId,
    this.selectedOfficeForSA,
  });

  @override
  State<LeaveRequestsScreen> createState() => _LeaveRequestsScreenState();
}

class _LeaveRequestsScreenState extends State<LeaveRequestsScreen>
    with SingleTickerProviderStateMixin {
  final _repo = LeaveRepository();
  late final TabController _tab;
  final _fmt = DateFormat('dd MMM');

  final TextEditingController _searchC = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this); // Pending / Approved / Rejected
    _searchC.addListener(() {
      setState(() {
        _query = _searchC.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    _searchC.dispose();
    super.dispose();
  }

  BoxDecoration _headerCardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 4))],
      border: Border.all(color: const Color(0xFFE8ECEF)),
    );
  }

  BoxDecoration _listCardDecoration() {
    return BoxDecoration(
      gradient: LinearGradient(colors: [Colors.white, kPrimary.withOpacity(0.02)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 4))],
      border: Border.all(color: const Color(0xFFE8ECEF)),
    );
  }

  InputDecoration _searchDec() {
    return InputDecoration(
      hintText: 'Search by user or category',
      prefixIcon: const Icon(Icons.search),
      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
      filled: true,
      fillColor: Colors.transparent,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      suffixIcon: _query.isEmpty
          ? null
          : IconButton(icon: const Icon(Icons.close), onPressed: () => _searchC.clear()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Leave Requests',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(104),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search box inside subtle card
                Container(
                  height: 44,
                  decoration: _headerCardDecoration(),
                  child: TextField(
                    controller: _searchC,
                    decoration: _searchDec(),
                  ),
                ),
                const SizedBox(height: 10),

                // Tabs with gradient background
                Container(
                  height: 38,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kPrimary, kPrimaryDark],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: kPrimaryDark.withOpacity(0.12), blurRadius: 12, offset: const Offset(0, 6)),
                    ],
                  ),
                  child: TabBar(
                    controller: _tab,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    indicator: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                    splashBorderRadius: BorderRadius.circular(12),
                    tabs: const [
                      Tab(text: 'Pending'),
                      Tab(text: 'Approved'),
                      Tab(text: 'Rejected'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: TabBarView(
          controller: _tab,
          children: [
            _RequestsList(
              stream: _repo.streamOffice(
                role: widget.role,
                officeId: widget.officeId,
                officeFilterForSA: widget.selectedOfficeForSA,
                statusFilter: 'Pending',
              ),
              emptyText: 'No pending leaves',
              fmt: _fmt,
              highlightCertificate: true,
              query: _query,
              listCardDecoration: _listCardDecoration(),
            ),
            _RequestsList(
              stream: _repo.streamOffice(
                role: widget.role,
                officeId: widget.officeId,
                officeFilterForSA: widget.selectedOfficeForSA,
                statusFilter: 'Approved',
              ),
              emptyText: 'No approved leaves',
              fmt: _fmt,
              query: _query,
              listCardDecoration: _listCardDecoration(),
            ),
            _RequestsList(
              stream: _repo.streamOffice(
                role: widget.role,
                officeId: widget.officeId,
                officeFilterForSA: widget.selectedOfficeForSA,
                statusFilter: 'Rejected',
              ),
              emptyText: 'No rejected leaves',
              fmt: _fmt,
              query: _query,
              listCardDecoration: _listCardDecoration(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable list for each tab.
class _RequestsList extends StatelessWidget {
  final Stream<List<LeaveRequest>> stream;
  final String emptyText;
  final DateFormat fmt;
  final bool highlightCertificate;
  final String query;
  final BoxDecoration listCardDecoration;

  const _RequestsList({
    required this.stream,
    required this.emptyText,
    required this.fmt,
    this.highlightCertificate = false,
    this.query = '',
    required this.listCardDecoration,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<LeaveRequest>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snap.data ?? const <LeaveRequest>[];

        // Remove leaves that ended more than 30 days ago to prevent crowding.
        final cutoff = DateTime.now().subtract(const Duration(days: 30));
        final recentList = list.where((r) {
          // Use r.toDate if available; fallback to r.fromDate if needed.
          final DateTime end = r.toDate;
          return !end.isBefore(cutoff);
        }).toList();

        // Local filter by search query (userName or category)
        final q = query.toLowerCase();
        final filtered = q.isEmpty
            ? recentList
            : recentList.where((r) {
          final name = (r.userName ?? '').toLowerCase();
          final category = (r.category ?? '').toLowerCase();
          return name.contains(q) || category.contains(q);
        }).toList();

        if (filtered.isEmpty) {
          return Center(
            child: Text(
              q.isEmpty ? emptyText : 'No results for "$q"',
              style: const TextStyle(color: Colors.black54, fontSize: 14),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (_, i) {
            final r = filtered[i];
            return _RequestTile(
              r: r,
              fmt: fmt,
              showCertificateBadge: highlightCertificate && (r.certificateRequired == true),
              onTap: () {
                final status = (r.status).toLowerCase();
                if (status == 'pending') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ApproveLeaveScreen(request: r),
                    ),
                  );
                } else {
                  // Show a compact details sheet for Approved/Rejected
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => Container(
                      margin: const EdgeInsets.only(top: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 12, offset: const Offset(0, -6))],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: _StatusSheet(r: r, fmt: fmt),
                      ),
                    ),
                  );
                }
              },
              listCardDecoration: listCardDecoration,
            );
          },
        );
      },
    );
  }
}

class _RequestTile extends StatelessWidget {
  final LeaveRequest r;
  final DateFormat fmt;
  final bool showCertificateBadge;
  final VoidCallback onTap;
  final BoxDecoration listCardDecoration;

  const _RequestTile({
    required this.r,
    required this.fmt,
    required this.onTap,
    this.showCertificateBadge = false,
    required this.listCardDecoration,
  });

  @override
  Widget build(BuildContext context) {
    final dates = '${fmt.format(r.fromDate)} - ${fmt.format(r.toDate)}';

    final double daysDouble = r.amountDays ?? (r.toDate.difference(r.fromDate).inDays + 1).toDouble();
    final daysLabel = daysDouble % 1 == 0 ? daysDouble.toStringAsFixed(0) : daysDouble.toStringAsFixed(1);

    return Container(
      decoration: listCardDecoration,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar / leading with circular gradient
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kPrimary, kPrimaryDark],
                    ),
                    boxShadow: [BoxShadow(color: kPrimaryDark.withOpacity(0.12), blurRadius: 6, offset: const Offset(0, 4))],
                  ),
                  child: Center(child: Text((r.userName.isEmpty ? '?' : r.userName[0]).toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                ),
                const SizedBox(width: 12),

                // Main content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row: name + status chip
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r.userName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _StatusChip(status: r.status),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Dates
                      Text(
                        dates,
                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                      const SizedBox(height: 8),

                      // Category + amount days + optional certificate badge
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _InfoChip(icon: Icons.category_outlined, label: r.category),
                          _InfoChip(icon: Icons.timelapse, label: '$daysLabel day(s)'),
                          if (showCertificateBadge)
                            const _Badge(
                              text: 'Certificate Required',
                              bg: Color(0xFFFFF2E5),
                              fg: Color(0xFF9A4E00),
                              icon: Icons.health_and_safety_outlined,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: Colors.black45),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    // white pill with subtle border to match other app chips
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE8ECEF)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 6, offset: const Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: kPrimary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final IconData? icon;

  const _Badge({
    required this.text,
    required this.bg,
    required this.fg,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    // warm badge but with subtle border for depth
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withOpacity(0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 11.5, letterSpacing: 0.2),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase();
    Color bg;
    Color fg;
    switch (s) {
      case 'approved':
        bg = const Color(0xFFE7F6EC);
        fg = const Color(0xFF1E7D44);
        break;
      case 'rejected':
        bg = const Color(0xFFFDEBEC);
        fg = const Color(0xFFB3261E);
        break;
      default:
        bg = const Color(0xFFEEF2FF);
        fg = const Color(0xFF3147AE);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: bg.withOpacity(0.9)),
      ),
      child: Text(
        status,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _StatusSheet extends StatelessWidget {
  final LeaveRequest r;
  final DateFormat fmt;
  const _StatusSheet({required this.r, required this.fmt});

  @override
  Widget build(BuildContext context) {
    final isApproved = r.status.toLowerCase() == 'approved';
    final isRejected = r.status.toLowerCase() == 'rejected';

    final statusColor = isApproved ? const Color(0xFF1E7D44) : (isRejected ? const Color(0xFFB3261E) : const Color(0xFF3147AE));

    final dates = '${fmt.format(r.fromDate)} - ${fmt.format(r.toDate)}';

    final double daysDouble = r.amountDays ?? (r.toDate.difference(r.fromDate).inDays + 1).toDouble();
    final daysLabel = daysDouble % 1 == 0 ? daysDouble.toStringAsFixed(0) : daysDouble.toStringAsFixed(1);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [statusColor.withOpacity(0.15), Colors.white]),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(8),
                child: Icon(
                  isApproved ? Icons.check_circle_rounded : (isRejected ? Icons.cancel_rounded : Icons.info_rounded),
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isApproved ? 'Approved' : (isRejected ? 'Rejected' : r.status),
                style: TextStyle(color: statusColor, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE8ECEF))),
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _row('Employee', r.userName),
                _row('Category', r.category),
                _row('Dates', dates),
                _row('Days', '$daysLabel'),
                if ((r.description ?? '').isNotEmpty) _row('Description', r.description ?? ''),
                if (isApproved) _row('Paid', (r.paid ?? false) ? 'Yes' : 'No'),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(k, style: const TextStyle(color: Colors.black54))),
          Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

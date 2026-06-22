import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:workwise/state/user_notifier.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color(0xFF19345A);
const Color kSurface = Color(0xFFF6F7FB);

const int kDefaultExpiryDays = 30;

class ViewAnnouncementsPage extends StatefulWidget {
  final String? role;
  final String? officeId;

  const ViewAnnouncementsPage({Key? key, this.role, this.officeId}) : super(key: key);

  @override
  State<ViewAnnouncementsPage> createState() => _ViewAnnouncementsPageState();
}

class _ViewAnnouncementsPageState extends State<ViewAnnouncementsPage> {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchTerm = '';
  bool _purging = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() {
        _searchTerm = _searchCtrl.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Query _buildQuery(String roleLower, String? officeId) {
    final base = _fs.collection('announcements').orderBy('createdAt', descending: true);
    if (roleLower == 'superadmin') {
      return base;
    } else {
      final office = officeId ?? '';
      return base.where('officeId', isEqualTo: office);
    }
  }

  String _formatDate(Timestamp? ts) {
    if (ts == null) return '';
    return DateFormat('dd MMM').format(ts.toDate());
  }

  String _formatExpiry(Timestamp? expiresAt) {
    if (expiresAt == null) return 'Expires in $kDefaultExpiryDays days';
    final dt = expiresAt.toDate();
    return 'Expires on ${DateFormat('dd MMM yyyy').format(dt)}';
  }

  Timestamp _computeExpiry(Timestamp createdAt) {
    final dt = createdAt.toDate().add(const Duration(days: kDefaultExpiryDays));
    return Timestamp.fromDate(dt);
  }

  List<QueryDocumentSnapshot> _applyClientFilter(List<QueryDocumentSnapshot> docs) {
    final now = DateTime.now().toUtc();
    final filteredByExpiry = docs.where((d) {
      final data = d.data() as Map<String, dynamic>;
      final createdAt = data['createdAt'] as Timestamp?;
      final expiresAt = data['expiresAt'] as Timestamp?;
      Timestamp effectiveExpiry;
      if (expiresAt != null) {
        effectiveExpiry = expiresAt;
      } else if (createdAt != null) {
        effectiveExpiry = _computeExpiry(createdAt);
      } else {
        return true;
      }
      return effectiveExpiry.toDate().isAfter(now);
    }).toList();

    if (_searchTerm.isEmpty) return filteredByExpiry;
    return filteredByExpiry.where((d) {
      final data = d.data() as Map<String, dynamic>;
      final title = (data['title'] ?? '').toString().toLowerCase();
      final desc = (data['description'] ?? '').toString().toLowerCase();
      return title.contains(_searchTerm) || desc.contains(_searchTerm);
    }).toList();
  }

  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return const Color(0xFFFFE6E6);
      case 'medium':
        return const Color(0xFFFFF8E6);
      case 'low':
      default:
        return const Color(0xFFE8F5E9);
    }
  }

  Color _priorityTextColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return const Color(0xFFD32F2F);
      case 'medium':
        return const Color(0xFFF57C00);
      case 'low':
      default:
        return const Color(0xFF2E7D32);
    }
  }

  Widget _announcementCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final title = (data['title'] ?? '').toString();
    final desc = (data['description'] ?? '').toString();
    final createdAt = data['createdAt'] as Timestamp?;
    final expiresAt = data['expiresAt'] as Timestamp?;
    final priority = (data['priority'] ?? 'Low').toString();
    final dateStr = _formatDate(createdAt);
    final expiryStr = expiresAt != null
        ? _formatExpiry(expiresAt)
        : (createdAt != null ? _formatExpiry(_computeExpiry(createdAt)) : 'Expires in $kDefaultExpiryDays days');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECEFF3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark]),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.campaign, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _priorityColor(priority),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(priority,
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700, color: _priorityTextColor(priority))),
                ),
              ],
            ),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(desc, style: const TextStyle(fontSize: 14, color: Colors.black87)),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                if (dateStr.isNotEmpty)
                  Text(
                    'Posted $dateStr',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                const Spacer(),
                Text(expiryStr,
                    style: const TextStyle(fontSize: 12, color: Colors.redAccent, fontWeight: FontWeight.w500)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _purgeExpiredAnnouncements({required String roleLower, String? officeId}) async {
    if (roleLower != 'admin' && roleLower != 'superadmin') {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Not authorized')));
      return;
    }

    setState(() => _purging = true);
    try {
      final now = DateTime.now().toUtc();
      const int pageSize = 300;
      int deleted = 0;

      Query baseQuery = _fs.collection('announcements');
      if (roleLower != 'superadmin') {
        baseQuery = baseQuery.where('officeId', isEqualTo: officeId ?? '');
      }

      final snapshot = await baseQuery.get();
      final docs = snapshot.docs;
      final toDelete = <QueryDocumentSnapshot>[];

      for (final d in docs) {
        final data = d.data() as Map<String, dynamic>;
        final expiresAt = data['expiresAt'] as Timestamp?;
        final createdAt = data['createdAt'] as Timestamp?;
        DateTime? effectiveExpiry;
        if (expiresAt != null) {
          effectiveExpiry = expiresAt.toDate();
        } else if (createdAt != null) {
          effectiveExpiry = createdAt.toDate().add(const Duration(days: kDefaultExpiryDays));
        }
        if (effectiveExpiry != null && !effectiveExpiry.isAfter(now)) {
          toDelete.add(d);
        }
      }

      for (var i = 0; i < toDelete.length; i += pageSize) {
        final batch = _fs.batch();
        final slice = toDelete.sublist(i, (i + pageSize).clamp(0, toDelete.length));
        for (final doc in slice) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        deleted += slice.length;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Deleted $deleted expired announcements')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to purge expired announcements: $e')));
    } finally {
      if (mounted) setState(() => _purging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserNotifier?>()?.user;
    final resolvedRole = (widget.role ?? user?.role ?? '').toLowerCase();
    final resolvedOfficeId = widget.officeId ?? user?.officeId;
    final roleLower = resolvedRole;
    final isSuper = roleLower == 'superadmin';
    final query = _buildQuery(roleLower, resolvedOfficeId);

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Announcements',
            style: TextStyle(color: kPrimary, fontWeight: FontWeight.w700)),
        actions: [
          if (roleLower == 'admin' || roleLower == 'superadmin')
            IconButton(
              icon: _purging
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.cleaning_services, color: kPrimaryDark),
              tooltip: 'Purge expired announcements',
              onPressed:
              _purging ? null : () => _purgeExpiredAnnouncements(roleLower: roleLower, officeId: resolvedOfficeId),
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 4))
                  ],
                ),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Search announcements...',
                    prefixIcon: Icon(Icons.search, color: kPrimary),
                    border: InputBorder.none,
                    contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: query.snapshots(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      final msg = snap.error.toString();
                      if (msg.contains('FAILED_PRECONDITION') && msg.contains('index')) {
                        return const Center(
                          child: Text(
                            'This query needs a Firestore index.\nOpen the console link from logs to create it.',
                            textAlign: TextAlign.center,
                          ),
                        );
                      }
                      return Center(child: Text('Error: ${snap.error}'));
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = snap.data!.docs;
                    final filtered = _applyClientFilter(docs);

                    if (filtered.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.campaign_outlined, size: 80, color: Colors.black26),
                            const SizedBox(height: 14),
                            Text(
                              isSuper ? 'No announcements yet.' : 'No announcements found.',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'All announcements will appear here once published.',
                              style: TextStyle(color: Colors.black54),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) => _announcementCard(filtered[index]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

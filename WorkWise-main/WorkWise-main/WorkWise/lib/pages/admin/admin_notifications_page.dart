// lib/pages/admin_notifications_page.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../services/notification_repository.dart';
import '../../models/task_notification.dart';
import '../../state/user_notifier.dart';

const Color kPrimary = Color(0xFF0E2A57);

class AdminNotificationsPage extends StatefulWidget {
  const AdminNotificationsPage({Key? key}) : super(key: key);

  @override
  State<AdminNotificationsPage> createState() => _AdminNotificationsPageState();
}

class _AdminNotificationsPageState extends State<AdminNotificationsPage> {
  final _repo = NotificationRepository();

  String? _officeFilter; // superadmin filter (officeId)
  // valid back-end statuses: 'pending' | 'assigned' | 'dismissed'
  String? _statusFilter = 'pending'; // null => All

  bool _loadingCount = false;
  int _pendingCount = 0;
  bool _acting = false; // disable buttons while accepting/dismissing

  @override
  void initState() {
    super.initState();
    _refreshCount();
  }

  Future<void> _refreshCount() async {
    setState(() => _loadingCount = true);
    final user = context.read<UserNotifier>().user;
    final role = (user?.role ?? '').toLowerCase();
    final officeId = role == 'superadmin'
        ? (_officeFilter ?? '')
        : (user?.officeId ?? '');
    final cnt = await _repo
        .pendingCount(officeId: officeId.trim().isEmpty ? null : officeId.trim());
    if (!mounted) return;
    setState(() {
      _pendingCount = cnt;
      _loadingCount = false;
    });
  }

  Future<void> _openEditAndAccept(TaskNotification n) async {
    final edited = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (_) => _EditTaskDialog(initial: n.payload),
    );
    if (edited == null) return; // canceled

    final admin = context.read<UserNotifier>().user;
    try {
      setState(() => _acting = true);
      final createdId = await _repo.acceptNotification(
        notificationId: n.id,
        adminUid: admin?.uid ?? '',
        overridePayload: edited,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Task created: $createdId')));
      await _refreshCount();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserNotifier>().user;
    final role = (user?.role ?? '').toLowerCase();
    final isSA = role == 'superadmin';

    final officeIdForStream = isSA
        ? (_officeFilter?.trim().isEmpty == true ? null : _officeFilter?.trim())
        : (user?.officeId ?? '');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Queue'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _refreshCount();
              setState(() {}); // nudge StreamBuilder
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Stack(
              alignment: Alignment.topRight,
              children: [
                const CircleAvatar(child: Icon(Icons.notifications)),
                Positioned(
                  right: -6,
                  top: -6,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                    child: _loadingCount
                        ? const SizedBox(
                      width: 12, height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                        : Text(
                      _pendingCount.toString(),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isSA)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextFormField(
                decoration: InputDecoration(
                  labelText: 'Filter by Office ID (blank = all)',
                  prefixIcon: const Icon(Icons.apartment),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                initialValue: _officeFilter,
                onChanged: (v) {
                  setState(() => _officeFilter = v.trim().isEmpty ? null : v.trim());
                  _refreshCount();
                },
              ),
            ),
          const SizedBox(height: 10),

          // Status filter pills
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              children: [
                _statusPill('Pending', 'pending'),
                _statusPill('Assigned', 'assigned'),   // <- was 'accepted'
                _statusPill('Dismissed', 'dismissed'),
                _statusPill('All', null),
              ],
            ),
          ),
          const SizedBox(height: 6),

          Expanded(
            child: StreamBuilder<List<TaskNotification>>(
              stream: _repo.streamNotifications(
                officeId: officeIdForStream,
                // repo signature is: status (default 'pending'); pass '' to fetch all
                status: _statusFilter ?? '',
              ),
              builder: (ctx, snap) {
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = List<TaskNotification>.from(snap.data!);

                // Sort newest first by createdAt, with robust type handling
                items.sort((a, b) {
                  final aDt = _asDateTime(a.createdAt) ?? DateTime.fromMillisecondsSinceEpoch(0);
                  final bDt = _asDateTime(b.createdAt) ?? DateTime.fromMillisecondsSinceEpoch(0);
                  return bDt.compareTo(aDt);
                });

                if (items.isEmpty) {
                  return const Center(child: Text('No items for this filter'));
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    await _refreshCount();
                    setState(() {});
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (c, i) {
                      final n = items[i];
                      final title = _titleFor(n);
                      final subtitle = _subtitleFor(n);
                      final officeText =
                          'Office: ${n.officeId.isEmpty ? 'All' : n.officeId}';
                      final createdAtText = _createdAtFor(n);

                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 6),
                              if (subtitle != null && subtitle.isNotEmpty)
                                Text(
                                  subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              const SizedBox(height: 6),
                              Text(officeText, style: const TextStyle(fontSize: 12)),
                              if (createdAtText != null) ...[
                                const SizedBox(height: 2),
                                Text(createdAtText, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                              ],
                            ],
                          ),
                          trailing: SizedBox(
                            width: 160,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.visibility_outlined),
                                  tooltip: 'View payload',
                                  onPressed: () => _showPayload(n),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, color: Colors.redAccent),
                                  tooltip: 'Dismiss',
                                  onPressed: _acting ? null : () async {
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (_) => AlertDialog(
                                        title: const Text('Dismiss request?'),
                                        content: const Text('This will mark the request as dismissed.'),
                                        actions: [
                                          TextButton(
                                              onPressed: () => Navigator.pop(context, false),
                                              child: const Text('Cancel')),
                                          TextButton(
                                              onPressed: () => Navigator.pop(context, true),
                                              child: const Text('Dismiss')),
                                        ],
                                      ),
                                    );
                                    if (ok == true) {
                                      try {
                                        setState(() => _acting = true);
                                        await _repo.dismissNotification(
                                          notificationId: n.id,
                                          dismissedBy: user?.uid,
                                        );
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(content: Text('Dismissed')));
                                        await _refreshCount();
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(SnackBar(content: Text('Error: $e')));
                                      } finally {
                                        if (mounted) setState(() => _acting = false);
                                      }
                                    }
                                  },
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: kPrimary,
                                    disabledBackgroundColor: Colors.grey.shade400,
                                  ),
                                  child: const Text('Accept'),
                                  onPressed: _acting ? null : () => _openEditAndAccept(n),
                                ),
                              ],
                            ),
                          ),
                          onTap: () => _showPayload(n),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- helpers ---------------------------------------------------------------

  // Normalize to DateTime for Timestamp/DateTime/int epoch
  DateTime? _asDateTime(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    try {
      final toDate = v.toDate; // Firestore Timestamp has toDate()
      if (toDate is DateTime) return toDate;
    } catch (_) {}
    if (v is int) {
      return DateTime.fromMillisecondsSinceEpoch(v);
    }
    return null;
  }

  Widget _statusPill(String label, String? value) {
    final selected = _statusFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _statusFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? kPrimary : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? kPrimary : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(color: selected ? Colors.white : Colors.black),
        ),
      ),
    );
  }

  String _titleFor(TaskNotification n) {
    if (n.type == 'auto_task') {
      return (n.payload['taskTitle'] ?? 'Auto Task').toString();
    }
    return (n.payload['title'] ?? n.type).toString();
  }

  String? _subtitleFor(TaskNotification n) {
    if (n.payload['taskDescription'] != null) {
      return n.payload['taskDescription'].toString();
    }
    if (n.payload['body'] != null) {
      return n.payload['body'].toString();
    }
    return null;
  }

  String? _createdAtFor(TaskNotification n) {
    final dt = _asDateTime(n.createdAt);
    if (dt == null) return null;
    return DateFormat('yyyy-MM-dd HH:mm').format(dt);
  }

  void _showPayload(TaskNotification n) {
    final pretty = const JsonEncoder.withIndent('  ').convert(n.payload);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(n.type),
        content: SingleChildScrollView(
          child: SelectableText(pretty),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }
}

/// Dialog to edit payload before accept (simple form that maps common task fields)
class _EditTaskDialog extends StatefulWidget {
  final Map<String, dynamic> initial;
  const _EditTaskDialog({Key? key, required this.initial}) : super(key: key);

  @override
  State<_EditTaskDialog> createState() => _EditTaskDialogState();
}

class _EditTaskDialogState extends State<_EditTaskDialog> {
  late TextEditingController _title;
  late TextEditingController _desc;
  late TextEditingController _assignedTo;
  String? _priority;
  String? _difficulty;

  @override
  void initState() {
    super.initState();
    final m = widget.initial;
    _title = TextEditingController(
        text: m['taskTitle']?.toString() ?? m['title']?.toString() ?? '');
    _desc = TextEditingController(
        text: m['taskDescription']?.toString() ?? m['body']?.toString() ?? '');
    _assignedTo = TextEditingController(text: m['assignedTo']?.toString() ?? '');
    _priority = (m['priority']?.toString()) ?? 'low';
    _difficulty = (m['difficulty']?.toString()) ?? 'medium';
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _assignedTo.dispose();
    super.dispose();
  }

  bool get _valid => _title.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit & Accept Task'),
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _desc,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _assignedTo,
              decoration: const InputDecoration(labelText: 'Assign To (userId)'),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _priority,
              items: const [
                DropdownMenuItem(value: 'high', child: Text('High')),
                DropdownMenuItem(value: 'medium', child: Text('Medium')),
                DropdownMenuItem(value: 'low', child: Text('Low')),
              ],
              onChanged: (v) => setState(() => _priority = v),
              decoration: const InputDecoration(labelText: 'Priority'),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _difficulty,
              items: const [
                DropdownMenuItem(value: 'hard', child: Text('Hard')),
                DropdownMenuItem(value: 'medium', child: Text('Medium')),
                DropdownMenuItem(value: 'easy', child: Text('Easy')),
              ],
              onChanged: (v) => setState(() => _difficulty = v),
              decoration: const InputDecoration(labelText: 'Difficulty'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimary,
            disabledBackgroundColor: Colors.grey.shade400,
          ),
          onPressed: _valid
              ? () {
            final out = {
              'taskTitle': _title.text.trim(),
              'taskDescription': _desc.text.trim(),
              'assignedTo': _assignedTo.text.trim(),
              'priority': _priority,
              'difficulty': _difficulty,
            };
            Navigator.pop(context, out);
          }
              : null,
          child: const Text('Create Task'),
        ),
      ],
    );
  }
}

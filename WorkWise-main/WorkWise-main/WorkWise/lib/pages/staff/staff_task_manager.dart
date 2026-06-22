// lib/pages/staff_task_manager.dart
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/task_model.dart';
import '../../services/task_repository.dart';
import '../../state/task_notifier.dart';
import '../../services/batch_repository.dart';
import '../../models/batch_model.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kSurface = Color(0xFFF6F7FB);

/// Entry page for STAFF to view their assigned tasks
class TaskManagerStaffPage extends StatefulWidget {
  final String currentUserUid;
  final String position; // e.g. "admission counsellor", "mentor", "video editor", "crm executive"
  final String officeId;

  const TaskManagerStaffPage({
    Key? key,
    required this.currentUserUid,
    required this.position,
    required this.officeId,
  }) : super(key: key);

  @override
  State<TaskManagerStaffPage> createState() => _TaskManagerStaffPageState();
}

class _TaskManagerStaffPageState extends State<TaskManagerStaffPage> {
  String? _tab; // null=All, 'missed', 'finished'
  late final TaskRepository _taskRepo;

  @override
  void initState() {
    super.initState();
    _taskRepo = context.read<TaskRepository>(); // safe in initState
  }

  Stream<List<TaskModel>> _taskStream() {
    final status = _tab == 'finished'
        ? 'done'
        : _tab == 'missed'
        ? 'missed'
        : null;
    return _taskRepo.streamTasksForUser(widget.currentUserUid, statusFilter: status);
  }

  Widget _tabPill(String label, String? value) {
    final selected = _tab == value;
    return GestureDetector(
      onTap: () => setState(() => _tab = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? kPrimary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? kPrimary : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(color: selected ? Colors.white : Colors.black),
        ),
      ),
    );
  }

  DateTime? _asDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    return DateTime.tryParse(raw.toString());
  }

  String _dateLine(TaskModel t) {
    DateTime? s, e;
    final m = t.metrics ?? {};
    if (t.taskFrom is Timestamp) s = (t.taskFrom as Timestamp).toDate();
    if (t.taskTo is Timestamp) e = (t.taskTo as Timestamp).toDate();
    s ??= _asDate(m['startDate']);
    e ??= _asDate(m['endDate']);
    if (s != null && e != null) {
      return '${DateFormat('d MMM').format(s)} — ${DateFormat('d MMM').format(e)}';
    } else if (s != null) {
      return DateFormat('d MMM').format(s);
    }
    final created = t.createdAt?.toDate();
    return created == null ? '' : DateFormat('d MMM').format(created);
  }

  Future<void> _maybeAutoMiss(TaskModel t, DateTime deadline) async {
    // Auto-mark video editor task missed if deadline has passed and not done/missed
    final s = t.status.toLowerCase();
    if (DateTime.now().isAfter(deadline) && s != 'done' && s != 'missed') {
      try {
        await _taskRepo.updateTaskStatus(t.id, 'missed');
      } catch (_) {}
    }
  }

  /// Subtitle:
  /// - Video Editor: show counts + deadline (and auto-miss check)
  /// - Mentor/Admission/others: previous logic
  Widget _subtitleFor(TaskModel t) {
    final m = t.metrics ?? {};
    final role = t.role.toLowerCase();

    // ----- VIDEO EDITOR TILE SUBTITLE -----
    if (role.contains('video')) {
      final reel = (m['reelCount'] ?? 0).toString();
      final story = (m['storyCount'] ?? 0).toString();
      final longForm = (m['longFormCount'] ?? 0).toString();

      // Accept either 'videoDeadline' or 'deadline' from admin
      final deadline =
          _asDate(m['videoDeadline']) ?? _asDate(m['deadline']) ?? _asDate(t.taskTo);
      final deadlineStr = deadline == null ? '—' : DateFormat('d MMM').format(deadline);

      if (deadline != null) {
        // fire-and-forget auto miss
        _maybeAutoMiss(t, deadline);
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reels: $reel  •  Stories: $story  •  Long Form: $longForm',
              style: const TextStyle(fontSize: 13, color: Colors.black87)),
          const SizedBox(height: 4),
          Text('Deadline: $deadlineStr',
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      );
    }

    // ----- BATCH + SESSION (e.g., mentor tasks) -----
    final batchId = (m['batchId'] ?? '').toString();
    final sessionName = (m['sessionName'] ?? '').toString();

    if (batchId.isNotEmpty || sessionName.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Batch: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Flexible(child: _BatchNameText(batchId: batchId)),
            ],
          ),
          if (sessionName.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('Session: $sessionName', style: const TextStyle(fontSize: 13, color: Colors.black87)),
          ],
          finalLine(_dateLine(t)),
        ],
      );
    }

    // ----- ADMISSION COUNSELLOR -----
    if (role.contains('admission')) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AdmissionSubtitle(t),
          finalLine(_dateLine(t)),
        ],
      );
    }

    // ----- FALLBACK -----
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (t.description.isNotEmpty)
          Text(
            t.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        finalLine(_dateLine(t)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        title: const Text('Task Manager'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _tabPill('All', null),
                const SizedBox(width: 8),
                _tabPill('Missed', 'missed'),
                const SizedBox(width: 8),
                _tabPill('Finished', 'finished'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<TaskModel>>(
              stream: _taskStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Failed: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final tasks = snapshot.data!;
                if (tasks.isEmpty) {
                  return const Center(
                    child: Text('No tasks', style: TextStyle(color: Colors.black54)),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: tasks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final t = tasks[i];
                    return Material(
                      color: Colors.white,
                      elevation: 1,
                      borderRadius: BorderRadius.circular(12),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: const Icon(Icons.event_note, color: kPrimary),
                        title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: _subtitleFor(t),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TaskDetailRouter(
                              task: t,
                              position: widget.position,
                              officeId: widget.officeId,
                              currentUserUid: widget.currentUserUid,
                            ),
                          ),
                        ),
                      ),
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

  Widget finalLine(String txt) => txt.isEmpty
      ? const SizedBox.shrink()
      : Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(txt, style: const TextStyle(fontSize: 12, color: Colors.black54)),
  );
}

/// Chooses which page to open based on the staff position
class TaskDetailRouter extends StatelessWidget {
  final TaskModel task;
  final String position; // normalized/any-case
  final String officeId;
  final String currentUserUid;

  const TaskDetailRouter({
    Key? key,
    required this.task,
    required this.position,
    required this.officeId,
    required this.currentUserUid,
  }) : super(key: key);

  String get _pos => position.toLowerCase().trim();

  @override
  Widget build(BuildContext context) {
    if (_pos.contains('admission')) {
      return AdmissionCounsellorTaskPage(task: task, officeId: officeId);
    } else if (_pos.contains('mentor')) {
      return MentorTaskPage(task: task, officeId: officeId);
    } else if (_pos.contains('video')) {
      return VideoEditorTaskPage(task: task, officeId: officeId);
    } else if (_pos.contains('crm')) {
      return CrmExecutiveTaskPage(task: task, officeId: officeId);
    }
    // Fallback
    return UnknownRoleTaskPage(task: task);
  }
}

class UnknownRoleTaskPage extends StatelessWidget {
  final TaskModel task;
  const UnknownRoleTaskPage({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(task.title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: const Center(
        child: Text('This role does not have a custom page yet.'),
      ),
    );
  }
}

/// ===== Helper UI bits for Admission list cards =====

Widget _kv(String k, String v) => RichText(
  text: TextSpan(
    style: const TextStyle(color: Colors.black87, fontSize: 13),
    children: [
      TextSpan(text: '$k: ', style: const TextStyle(fontWeight: FontWeight.w600)),
      TextSpan(text: v),
    ],
  ),
);

class _BatchNameText extends StatelessWidget {
  final String? batchId;
  const _BatchNameText({this.batchId});
  @override
  Widget build(BuildContext context) {
    if (batchId == null || batchId!.isEmpty) return const Text('—');
    final fs = FirebaseFirestore.instance;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: fs.collection('batches').doc(batchId).snapshots(),
      builder: (_, snap) {
        final name = (snap.data?.data()?['name'] ?? '').toString();
        return Text(name.isEmpty ? batchId! : name,
            style: const TextStyle(fontSize: 13, color: Colors.black87));
      },
    );
  }
}

class _AdmissionSubtitle extends StatelessWidget {
  final TaskModel t;
  const _AdmissionSubtitle(this.t);

  @override
  Widget build(BuildContext context) {
    final m = t.metrics ?? {};
    final batchId = (m['batchId'] ?? '').toString();
    final target = (m['monthlyTarget'] ?? 0).toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Batch: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Flexible(child: _BatchNameText(batchId: batchId)),
          ],
        ),
        const SizedBox(height: 2),
        _kv('Target', target),
      ],
    );
  }
}

/// ---------------------------
/// ADMISSION COUNSELLOR STACK
/// ---------------------------

class AdmissionCounsellorTaskPage extends StatelessWidget {
  final TaskModel task;
  final String officeId;
  const AdmissionCounsellorTaskPage({
    Key? key,
    required this.task,
    required this.officeId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final m = task.metrics ?? {};
    final batchId = (m['batchId'] ?? '').toString();
    final monthlyTarget = (m['monthlyTarget'] ?? 0) as int;
    final targetMonthTs = m['targetMonth'];
    DateTime? targetMonth;
    if (targetMonthTs is Timestamp) targetMonth = targetMonthTs.toDate();
    if (targetMonthTs is DateTime) targetMonth = targetMonthTs;

    final monthLabel = targetMonth == null
        ? '—'
        : DateFormat('MMMM yyyy').format(DateTime(targetMonth.year, targetMonth.month, 1));

    return Scaffold(
      appBar: AppBar(
        title: Text(task.title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      backgroundColor: kSurface,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Material(
              color: Colors.white,
              elevation: 1,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Text('Batch: ', style: TextStyle(fontWeight: FontWeight.w600)),
                      Flexible(child: _BatchNameText(batchId: batchId)),
                    ]),
                    const SizedBox(height: 6),
                    _kv('Monthly Target', monthlyTarget.toString()),
                    const SizedBox(height: 6),
                    _kv('Target Month', monthLabel),
                    const Divider(height: 24),
                    _kv('Task Title', task.title),
                    if (task.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      _kv('Description', task.description),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _bigAction(
              icon: Icons.person_add_alt_1,
              text: 'Add Students',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => NewStudentFormPage(
                    taskId: task.id,
                    officeId: officeId,
                    assignedTo: task.assignedTo,
                    assignedBatchId: batchId, // pass assigned batch
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _bigAction(
              icon: Icons.edit_note,
              text: 'Edit Students',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditStudentFormPage(
                    officeId: officeId,
                    assignedBatchId: batchId, // filter by this batch
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bigAction({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 2,
        ),
        icon: Icon(icon, color: Colors.white),
        label: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        onPressed: onTap,
      ),
    );
  }
}

class NewStudentFormPage extends StatefulWidget {
  final String taskId;
  final String officeId;
  final String assignedTo;
  final String assignedBatchId; // fixed to assigned batch

  const NewStudentFormPage({
    Key? key,
    required this.taskId,
    required this.officeId,
    required this.assignedTo,
    required this.assignedBatchId,
  }) : super(key: key);

  @override
  State<NewStudentFormPage> createState() => _NewStudentFormPageState();
}

class _NewStudentFormPageState extends State<NewStudentFormPage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _advance = TextEditingController();

  final _leadSources = const [
    'Instagram',
    'LinkedIn',
    'Organic',
    'Lead Campaign',
    'Daily Stories',
    'Word of Mouth'
  ];
  String? _leadSource;

  bool _submitting = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _advance.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fill name & phone')));
      return;
    }
    final adv = int.tryParse(_advance.text.trim()) ?? 0;

    setState(() => _submitting = true);
    try {
      final taskRepo = context.read<TaskRepository>();
      await taskRepo.recordAdmission(
        counsellorId: widget.assignedTo,
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        batch: widget.assignedBatchId, // lock to assigned batch
        advanceAmount: adv,
        leadSource: _leadSource ?? 'Unknown',
        isOffline: true,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Student admitted')));
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Student'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Read-only assigned batch
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: ListTile(
                leading: const Icon(Icons.collections_bookmark),
                title: const Text('Batch'),
                subtitle: _BatchNameText(batchId: widget.assignedBatchId),
              ),
            ),
            const SizedBox(height: 12),

            _tf(_name, 'Student Name', Icons.edit),
            const SizedBox(height: 12),
            _tf(_phone, 'Enter Phone', Icons.phone, keyboard: TextInputType.phone),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: _leadSource,
              items: _leadSources.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
              onChanged: (v) => setState(() => _leadSource = v),
              decoration: _dec('Lead Source', Icons.campaign_outlined),
            ),
            const SizedBox(height: 12),

            _tf(_advance, 'Advance Amount', Icons.currency_rupee, keyboard: TextInputType.number),

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Admit →', style: TextStyle(color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  Widget _tf(TextEditingController c, String label, IconData icon, {TextInputType? keyboard}) {
    return TextField(
      controller: c,
      keyboardType: keyboard,
      decoration: _dec(label, icon),
    );
  }
}

class EditStudentFormPage extends StatelessWidget {
  final String officeId;
  final String assignedBatchId; // filter by assigned batch
  const EditStudentFormPage({
    super.key,
    required this.officeId,
    required this.assignedBatchId,
  });

  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Students'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: fs
            .collection('admissions')
            .where('batch', isEqualTo: assignedBatchId) // filtered
            .orderBy('createdAt', descending: true)
            .limit(100)
            .snapshots(),
        builder: (ctx, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No students in this batch yet'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemBuilder: (_, i) {
              final d = docs[i];
              final m = d.data();
              return ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const Icon(Icons.person),
                title: Text(m['name']?.toString() ?? '—'),
                subtitle: Text(m['phone']?.toString() ?? ''),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () async {
                    // create controllers with current values
                    final nameCtrl = TextEditingController(text: m['name']?.toString() ?? '');
                    final phoneCtrl = TextEditingController(text: m['phone']?.toString() ?? '');

                    // IMPORTANT: use the dialog's context inside builder to pop the dialog
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Edit Student'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
                            TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone')),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.of(dialogContext).pop(false); // close dialog -> returns false
                            },
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(dialogContext).pop(true); // close dialog -> returns true
                            },
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                    ) ??
                        false;

                    // controllers created above — dispose them after use
                    if (ok) {
                      try {
                        await d.reference.update({
                          'name': nameCtrl.text.trim(),
                          'phone': phoneCtrl.text.trim(),
                        });
                        // optional: show confirmation
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Student updated')));
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
                      }
                    }

                    nameCtrl.dispose();
                    phoneCtrl.dispose();
                  },
                ),
              );
            },
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemCount: docs.length,
          );
        },
      ),
    );
  }
}


/// -------------
/// MENTOR PAGE
/// -------------
class MentorTaskPage extends StatefulWidget {
  final TaskModel task;
  final String officeId;
  const MentorTaskPage({super.key, required this.task, required this.officeId});

  @override
  State<MentorTaskPage> createState() => _MentorTaskPageState();
}

class _MentorTaskPageState extends State<MentorTaskPage> {
  final _topicCtrl = TextEditingController();
  DateTime? _date; // editable
  String? _time; // editable

  String? _batchId;
  String? _sessionId;
  String? _sessionName;

  bool _loading = true;

  final _times = const [
    '8 am - 10 am',
    '10 am - 12 pm',
    '12 pm - 2 pm',
    '2 pm - 4 pm',
    '4 pm - 6 pm',
  ];

  @override
  void initState() {
    super.initState();

    final m = widget.task.metrics ?? {};
    _batchId = (m['batchId'] ?? '').toString();
    _sessionId = (m['sessionId'] ?? '').toString();
    _sessionName = (m['sessionName'] ?? '').toString();

    _prefillFromSession().whenComplete(() {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    _topicCtrl.dispose();
    super.dispose();
  }

  Future<void> _prefillFromSession() async {
    if (_batchId == null || _batchId!.isEmpty || _sessionId == null || _sessionId!.isEmpty) {
      return;
    }
    final doc = await FirebaseFirestore.instance
        .collection('batches')
        .doc(_batchId)
        .collection('sessions')
        .doc(_sessionId)
        .get();

    final data = doc.data();
    if (data == null) return;

    final topic = (data['name'] ?? data['title'] ?? '').toString();
    if (topic.isNotEmpty) _topicCtrl.text = topic;

    DateTime? dt;
    final rawDate = data['date'] ?? data['startDate'];
    if (rawDate is Timestamp) dt = rawDate.toDate();
    if (rawDate is DateTime) dt = rawDate;
    if (rawDate is String) dt = DateTime.tryParse(rawDate);
    if (dt != null) _date = dt;
  }

  Future<void> _markCompleted() async {
    if (_topicCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a topic')));
      return;
    }
    if (_date == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a session date')));
      return;
    }
    if (_time == null || _time!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a session time')));
      return;
    }

    final tasksCol = FirebaseFirestore.instance.collection('tasks');
    try {
      await tasksCol.doc(widget.task.id).update({
        'status': 'done',
        'metrics.actualTopic': _topicCtrl.text.trim(),
        'metrics.actualDate': Timestamp.fromDate(_date!),
        'metrics.actualTime': _time,
        'metrics.completedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Marked completed')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _readOnlyTile(
              label: 'Batch',
              leading: Icons.menu_book_outlined,
              child: _BatchNameText(batchId: _batchId),
            ),
            const SizedBox(height: 12),
            _readOnlyTile(
              label: 'Session',
              leading: Icons.format_list_numbered,
              child: Text(_sessionName?.isNotEmpty == true ? _sessionName! : (_sessionId ?? '—')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _topicCtrl,
              decoration: _dec('Session Topic', Icons.edit),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date ?? now,
                  firstDate: DateTime(now.year - 1),
                  lastDate: DateTime(now.year + 2),
                );
                if (picked != null) {
                  setState(() => _date = picked);
                }
              },
              child: InputDecorator(
                decoration: _dec('Session Date', Icons.date_range),
                child: Text(_date == null ? 'Select' : DateFormat('d MMM yyyy').format(_date!)),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _time,
              items: _times.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) => setState(() => _time = v),
              decoration: _dec('Session Time', Icons.schedule),
            ),
            const SizedBox(height: 20),
            // Task basics + Batch name (read-only)
            Material(
              color: Colors.white,
              elevation: 1,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _kv('Task Title', t.title),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Text('Batch: ', style: TextStyle(fontWeight: FontWeight.w600)),
                        Flexible(child: _BatchNameText(batchId: _batchId)),
                      ],
                    ),
                    if (t.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      _kv('Description', t.description),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check_box),
                label: const Text('Mark Completed →'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _markCompleted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _readOnlyTile({
    required String label,
    required IconData leading,
    required Widget child,
  }) {
    return Material(
      color: Colors.white,
      elevation: 1,
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        leading: Icon(leading),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: child,
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}

/// ------------------
/// VIDEO EDITOR PAGE
/// ------------------
class VideoEditorTaskPage extends StatefulWidget {
  final TaskModel task;
  final String officeId;
  const VideoEditorTaskPage({super.key, required this.task, required this.officeId});

  @override
  State<VideoEditorTaskPage> createState() => _VideoEditorTaskPageState();
}

class _VideoEditorTaskPageState extends State<VideoEditorTaskPage> {
  final _types = const ['Reel/Story', 'Long Form'];
  String? _type;
  final _name = TextEditingController();
  final _desc = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _markCompleted() async {
    try {
      await FirebaseFirestore.instance.collection('tasks').doc(widget.task.id).update({
        'status': 'done',
        'metrics.videoType': _type ?? '',
        'metrics.videoName': _name.text.trim(),
        'metrics.videoDesc': _desc.text.trim(),
        'metrics.completedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task.title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              value: _type,
              items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) => setState(() => _type = v),
              decoration: _dec('Video Type', Icons.movie_outlined),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              decoration: _dec('Video Name', Icons.drive_file_rename_outline),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _desc,
              decoration: _dec('Video Description', Icons.notes),
              maxLines: 4,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _markCompleted,
                style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('Mark Completed →', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}

/// --------------
/// CRM PAGE
/// --------------
class CrmExecutiveTaskPage extends StatefulWidget {
  final TaskModel task;
  final String officeId;
  const CrmExecutiveTaskPage({super.key, required this.task, required this.officeId});

  @override
  State<CrmExecutiveTaskPage> createState() => _CrmExecutiveTaskPageState();
}

class _CrmExecutiveTaskPageState extends State<CrmExecutiveTaskPage> {
  // Fixed batch from admin
  late final String _assignedBatchId;

  String? _studentId;
  String? _studentName;

  final _phone = TextEditingController();
  final _advance = TextEditingController();
  final _total = TextEditingController();
  final _paid = TextEditingController();

  int get _pending => (int.tryParse(_total.text) ?? 0) - (int.tryParse(_paid.text) ?? 0);

  final _fs = FirebaseFirestore.instance;

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _students = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _assignedBatchId = (widget.task.metrics?['batchId'] ?? '').toString(); // fixed

    // Load students admitted into this batch only
    _fs
        .collection('admissions')
        .where('batch', isEqualTo: _assignedBatchId)
        .orderBy('createdAt', descending: true)
        .limit(300)
        .get()
        .then((snap) {
      setState(() {
        _students = snap.docs;
        _loading = false;
      });
    }).catchError((e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
    });
  }

  @override
  void dispose() {
    _phone.dispose();
    _advance.dispose();
    _total.dispose();
    _paid.dispose();
    super.dispose();
  }

  Future<void> _saveCollection() async {
    if (_studentId == null || _studentId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select a student')));
      return;
    }

    final data = {
      'taskId': widget.task.id,
      'batchId': _assignedBatchId,
      'studentId': _studentId,
      'studentName': _studentName ?? '',
      'phone': _phone.text.trim(),
      'advance': int.tryParse(_advance.text.trim()) ?? 0,
      'total': int.tryParse(_total.text.trim()) ?? 0,
      'paid': int.tryParse(_paid.text.trim()) ?? 0,
      'pending': _pending,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': widget.task.assignedTo,
    };

    try {
      await _fs.collection('batches').doc(_assignedBatchId).collection('collections').add(data);

      await _fs.collection('tasks').doc(widget.task.id).collection('collections').add(data);

      await _fs.collection('tasks').doc(widget.task.id).update({
        'status': 'done',
        'metrics.lastCollectionAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Updated')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final studentsDropdown = DropdownButtonFormField<String>(
      value: _studentId,
      items: _students
          .map((d) => DropdownMenuItem(
        value: d.id,
        child: Text(d.data()['name']?.toString() ?? 'Unnamed'),
      ))
          .toList(),
      onChanged: (v) {
        setState(() {
          _studentId = v;
          final m = _students.firstWhere((e) => e.id == v).data();
          _studentName = (m['name'] ?? '').toString();
          _phone.text = m['phone']?.toString() ?? '';
        });
      },
      decoration: _dec('Select Student', Icons.person),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task.title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Fixed batch (read-only)
            Material(
              color: Colors.white,
              elevation: 1,
              borderRadius: BorderRadius.circular(12),
              child: ListTile(
                leading: const Icon(Icons.folder),
                title: const Text('Batch', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: _BatchNameText(batchId: _assignedBatchId),
              ),
            ),
            const SizedBox(height: 12),

            studentsDropdown,
            const SizedBox(height: 12),

            TextField(controller: _phone, decoration: _dec('Phone', Icons.phone)),
            const SizedBox(height: 12),

            TextField(
                controller: _advance,
                decoration: _dec('Advance Amount', Icons.currency_rupee),
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),

            TextField(
                controller: _total,
                decoration: _dec('Total Fees', Icons.price_change),
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),

            TextField(
                controller: _paid,
                decoration: _dec('Fees Paid', Icons.payments),
                keyboardType: TextInputType.number),

            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text('Pending: $_pending', style: const TextStyle(fontWeight: FontWeight.w600)),
            ),

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saveCollection,
                style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('Update →', style: TextStyle(color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}

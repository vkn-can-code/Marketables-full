// lib/pages/task_status_page.dart
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../models/task_model.dart';
import '../../services/employee_repository.dart';
import '../../services/task_repository.dart';
import '../../state/user_notifier.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const Color kSurface = Color(0xFFF6F7FB);

class TaskStatusPage extends StatefulWidget {
  final String role; // context/scope (not strictly required here)
  final String officeId;

  const TaskStatusPage({
    Key? key,
    required this.role,
    required this.officeId,
  }) : super(key: key);

  @override
  State<TaskStatusPage> createState() => _TaskStatusPageState();
}

class _TaskStatusPageState extends State<TaskStatusPage> {
  late final EmployeeRepository _employeeRepo;
  late final TaskRepository _taskRepo;

  final List<String> _employeeTypes = const [
    'Admission Counsellor',
    'Mentor',
    'CRM Executive',
    'Video Editor',
  ];
  String _selectedType = 'Admission Counsellor';

  bool _loadingEmployees = false;
  List<Employee> _employees = [];
  String? _selectedEmployeeUid;

  StreamSubscription<List<TaskModel>>? _tasksSub;
  List<TaskModel> _tasks = [];
  bool _loadingTasks = false;

  // tabs: null = All, 'finished', 'missed'
  String? _tab;

  @override
  void initState() {
    super.initState();
    _employeeRepo = context.read<EmployeeRepository>();
    _taskRepo = context.read<TaskRepository>();
    _fetchEmployeesForType();
  }

  @override
  void dispose() {
    _tasksSub?.cancel();
    super.dispose();
  }

  String _mapTypeToPosition(String type) {
    final key = type.toLowerCase();
    if (key.contains('admission')) return 'admission counsellor';
    if (key.contains('mentor')) return 'mentor';
    if (key.contains('crm')) return 'crm executive';
    if (key.contains('video')) return 'video editor';
    return type.toLowerCase();
  }


  Future<void> _fetchEmployeesForType() async {
    setState(() => _loadingEmployees = true);

    try {
      final pos = _mapTypeToPosition(_selectedType);

      // Check user access
      final userNotifier = context.read<UserNotifier>();
      final isSuperAdmin = userNotifier.isSuperAdmin;

      final list = await _employeeRepo.fetchEmployees(
        position: pos,
        officeId: isSuperAdmin ? null : widget.officeId,   // superadmin sees all offices
        superAdmin: isSuperAdmin,                          // repo override
      );

      list.sort((a, b) => a.name.compareTo(b.name));

      setState(() {
        _employees = list;

        // Reset selected employee if not in new list
        if (_selectedEmployeeUid == null ||
            !_employees.any((e) => e.uid == _selectedEmployeeUid)) {
          _selectedEmployeeUid = null;
          _cancelAndClearTasks();
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load employees: $e')),
      );
    } finally {
      setState(() => _loadingEmployees = false);
    }
  }


  void _cancelAndClearTasks() {
    _tasksSub?.cancel();
    setState(() {
      _tasks = [];
      _loadingTasks = false;
    });
  }

  void _subscribeTasksForEmployee(String uid) {
    _tasksSub?.cancel();
    if (uid.isEmpty) return;
    setState(() {
      _loadingTasks = true;
      _tasks = [];
    });

    _tasksSub = _taskRepo.streamTasksForUser(uid).listen((list) {
      list.sort((a, b) {
        final aTs = a.createdAt?.toDate() ?? DateTime(1970);
        final bTs = b.createdAt?.toDate() ?? DateTime(1970);
        return bTs.compareTo(aTs);
      });
      setState(() {
        _tasks = list;
        _loadingTasks = false;
      });
    }, onError: (err) {
      setState(() => _loadingTasks = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load tasks: $err')),
      );
    });
  }

  List<TaskModel> _filteredTasks() {
    if (_tab == null) return _tasks;
    if (_tab == 'finished') {
      return _tasks.where((t) {
        final s = t.status.toLowerCase();
        return s == 'done' || s == 'completed' || s == 'approved';
      }).toList();
    } else if (_tab == 'missed') {
      return _tasks.where((t) => t.status.toLowerCase() == 'missed').toList();
    }
    return _tasks;
  }

  Widget _tabPill(String label, String? value) {
    final selected = _tab == value;
    return GestureDetector(
      onTap: () => setState(() => _tab = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(colors: [kPrimary, kPrimaryDark])
              : null,
          color: selected ? null : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: selected ? kPrimary : Colors.grey.shade300),
          boxShadow: selected
              ? [
            BoxShadow(
                color: kPrimaryDark.withOpacity(0.14),
                blurRadius: 8,
                offset: const Offset(0, 3))
          ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
              color: selected ? Colors.white : Colors.black,
              fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  InputDecoration _inputDec(String label, {IconData? icon}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: icon != null ? Icon(icon, color: kPrimary) : null,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: kPrimary, width: 1.2)),
    );
  }

  BoxDecoration _controlDecoration() {
    return BoxDecoration(
      gradient: LinearGradient(colors: [Colors.white, kPrimary.withOpacity(0.02)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 3))],
      border: Border.all(color: const Color(0xFFE8ECEF)),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      gradient: LinearGradient(colors: [kPrimary.withOpacity(0.04), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3))],
      border: Border.all(color: const Color(0xFFE8ECEF)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final employeesDropdown = _loadingEmployees
        ? const SizedBox(
        height: 56,
        child: Center(child: CircularProgressIndicator()))
        : Container(
      decoration: _controlDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: DropdownButtonFormField<String>(
        value: _selectedEmployeeUid,
        decoration: _inputDec('Select Employee', icon: Icons.person),
        items: _employees
            .map((e) => DropdownMenuItem(value: e.uid, child: Text(e.name)))
            .toList(),
        onChanged: (v) {
          setState(() => _selectedEmployeeUid = v);
          if (v != null && v.isNotEmpty) {
            _subscribeTasksForEmployee(v);
          } else {
            _cancelAndClearTasks();
          }
        },
      ),
    );

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Task Status', style: TextStyle(fontWeight: FontWeight.w700)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.centerLeft, end: Alignment.centerRight),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: _controlDecoration(),
                padding: const EdgeInsets.all(12),
                child: DropdownButtonFormField<String>(
                  value: _selectedType,
                  decoration: _inputDec('Employee Type', icon: Icons.badge),
                  items: _employeeTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _selectedType = v;
                      _selectedEmployeeUid = null;
                      _tasks = [];
                    });
                    _fetchEmployeesForType();
                  },
                ),
              ),
              const SizedBox(height: 12),
              employeesDropdown,
              const SizedBox(height: 14),
              Row(
                children: [
                  _tabPill('All', null),
                  const SizedBox(width: 10),
                  _tabPill('Finished', 'finished'),
                  const SizedBox(width: 10),
                  _tabPill('Missed', 'missed'),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loadingTasks
                    ? const Center(child: CircularProgressIndicator(color: kPrimary))
                    : (_selectedEmployeeUid == null
                    ? const Center(
                    child: Text('Select an employee to show their tasks',
                        style: TextStyle(color: Colors.black54)))
                    : _filteredTasks().isEmpty
                    ? const Center(
                    child: Text('No tasks', style: TextStyle(color: Colors.black54)))
                    : ListView.separated(
                  itemCount: _filteredTasks().length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final t = _filteredTasks()[i];
                    if (t.role.toLowerCase().contains('admission')) {
                      return _AdmissionStatusCard(
                        task: t,
                        taskRepo: _taskRepo,
                        counsellorUid: _selectedEmployeeUid ?? '',
                      );
                    }
                    if (t.role.toLowerCase().contains('mentor')) {
                      return _MentorStatusCard(task: t);
                    }
                    if (t.role.toLowerCase().contains('crm')) {
                      return _CrmStatusCard(task: t);
                    }
                    if (t.role.toLowerCase().contains('video')) {
                      return _VideoEditorStatusCard(
                        task: t,
                        taskRepo: _taskRepo,
                      );
                    }
                    return _GenericCompactCard(task: t);
                  },
                )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ------------------------------
/// Mentor status card (batch/session/topic/date/time)
/// ------------------------------
class _MentorStatusCard extends StatelessWidget {
  final TaskModel task;
  const _MentorStatusCard({Key? key, required this.task}) : super(key: key);

  DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }

  @override
  Widget build(BuildContext context) {
    final m = task.metrics ?? {};
    final batchId = (m['batchId'] ?? '').toString();
    final sessionName = (m['sessionName'] ?? '').toString();

    final actualTopic = (m['actualTopic'] ?? '').toString();
    final actualDate = _toDate(m['actualDate']);
    final actualTime = (m['actualTime'] ?? '').toString();

    final topic = actualTopic.isNotEmpty ? actualTopic : (m['topic'] ?? '').toString();
    final dateStr = actualDate == null ? '' : DateFormat('d MMM yyyy').format(actualDate);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [kPrimary.withOpacity(0.04), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0,3))],
        border: Border.all(color: const Color(0xFFE8ECEF)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(task.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 8),
          Row(children: [
            const Text('Batch: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Flexible(child: _BatchNameInline(batchId: batchId)),
          ]),
          if (sessionName.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Session: $sessionName', style: const TextStyle(fontSize: 13, color: Colors.black87)),
          ],
          if (topic.isNotEmpty) ...[
            const SizedBox(height: 6),
            _kv('Topic', topic),
          ],
          if (dateStr.isNotEmpty) ...[
            const SizedBox(height: 4),
            _kv('Date', dateStr),
          ],
          if (actualTime.isNotEmpty) ...[
            const SizedBox(height: 4),
            _kv('Time', actualTime),
          ],
          if (task.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(task.description, style: const TextStyle(color: Colors.black87)),
          ],
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => RichText(
    text: TextSpan(
      style: const TextStyle(color: Colors.black87, fontSize: 13),
      children: [
        TextSpan(text: '$k: ', style: const TextStyle(fontWeight: FontWeight.w600)),
        TextSpan(text: v),
      ],
    ),
  );
}

/// ------------------------------
/// Admission Counsellor status card (NO status chip)
/// ------------------------------
class _AdmissionStatusCard extends StatelessWidget {
  final TaskModel task;
  final TaskRepository taskRepo;
  final String counsellorUid;

  const _AdmissionStatusCard({
    Key? key,
    required this.taskRepo,
    required this.task,
    required this.counsellorUid,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final m = task.metrics ?? {};
    final batchId = (m['batchId'] ?? '').toString();
    final target = (m['monthlyTarget'] ?? 0) is int
        ? (m['monthlyTarget'] as int)
        : int.tryParse((m['monthlyTarget'] ?? '0').toString()) ?? 0;

    DateTime? monthStart;
    final tm = m['targetMonth'];
    if (tm is Timestamp) {
      final d = tm.toDate();
      monthStart = DateTime(d.year, d.month, 1);
    } else if (tm is DateTime) {
      monthStart = DateTime(tm.year, tm.month, 1);
    }
    monthStart ??= DateTime(
      (task.createdAt?.toDate().year ?? DateTime.now().year),
      (task.createdAt?.toDate().month ?? DateTime.now().month),
      1,
    );
    final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 1).subtract(const Duration(seconds: 1));

    final fs = FirebaseFirestore.instance;
    final query = fs
        .collection('admissions')
        .where('counsellorId', isEqualTo: counsellorUid)
        .where('batch', isEqualTo: batchId)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(monthStart))
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(monthEnd));

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (ctx, snap) {
        final docs = snap.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        final achieved = docs.length;

        final now = DateTime.now();
        final shouldBeDone = achieved >= target && target > 0;
        final shouldBeMissed = now.isAfter(monthEnd) && achieved < target;

        if (shouldBeDone && task.status.toLowerCase() != 'done') {
          Future.microtask(() => taskRepo.updateTaskStatus(task.id, 'done'));
        } else if (shouldBeMissed && task.status.toLowerCase() != 'missed') {
          Future.microtask(() => taskRepo.updateTaskStatus(task.id, 'missed'));
        }

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => AdmissionStudentsPage(
                counsellorUid: counsellorUid,
                batchId: batchId,
                monthStart: monthStart!,
                title: task.title,
              ),
            ));
          },
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [kPrimary.withOpacity(0.04), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0,3))],
              border: Border.all(color: const Color(0xFFE8ECEF)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(task.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Batch:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  _BatchNameInline(batchId: batchId),
                  Text('• Target: $target'),
                  Text('• Achieved: $achieved'),
                  Text('• Month: ${DateFormat('MMM yyyy').format(monthStart!)}'),
                ],
              ),
              if (task.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(task.description, style: const TextStyle(color: Colors.black87)),
              ],
              const SizedBox(height: 10),
              const Divider(height: 20),
              const Text('Students', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              if (docs.isEmpty)
                const Text('No students yet', style: TextStyle(color: Colors.black54))
              else
                Column(
                  children: docs.take(3).map((d) {
                    final m = d.data();
                    final name = (m['name'] ?? '').toString();
                    final phone = (m['phone'] ?? '').toString();
                    final ts = (m['createdAt'] is Timestamp) ? (m['createdAt'] as Timestamp).toDate() : null;
                    final when = ts == null ? '' : DateFormat('d MMM').format(ts);
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topLeft, end: Alignment.bottomRight),
                        ),
                        child: Center(child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
                      ),
                      title: Text(name.isEmpty ? 'Unnamed' : name),
                      subtitle: Text(phone),
                      trailing: Text(when, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                    );
                  }).toList(),
                ),
            ]),
          ),
        );
      },
    );
  }
}

/// ------------------------------
/// CRM status card (shows Batch; tap to view staff-entered details)
/// ------------------------------
class _CrmStatusCard extends StatelessWidget {
  final TaskModel task;
  const _CrmStatusCard({Key? key, required this.task}) : super(key: key);

  DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }

  @override
  Widget build(BuildContext context) {
    final m = task.metrics ?? {};
    final batchId = (m['batchId'] ?? '').toString();

    DateTime? s = _toDate(m['startDate']) ?? task.taskFrom?.toDate();
    DateTime? e = _toDate(m['endDate']) ?? task.taskTo?.toDate();
    if (s == null && e == null) s = task.createdAt?.toDate();
    String dateLine = '';
    if (s != null && e != null) {
      dateLine = '${DateFormat('d MMM').format(s)} — ${DateFormat('d MMM').format(e)}';
    } else if (s != null) {
      dateLine = DateFormat('d MMM').format(s);
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [kPrimary.withOpacity(0.04), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0,3))],
        border: Border.all(color: const Color(0xFFE8ECEF)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        leading: dateLine.isEmpty
            ? const Icon(Icons.task, color: kPrimary)
            : Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today, size: 20, color: kPrimary),
            const SizedBox(height: 4),
            Text(dateLine, style: const TextStyle(fontSize: 11)),
          ],
        ),
        title: Text(task.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Batch: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Flexible(child: _BatchNameInline(batchId: batchId)),
              ],
            ),
            if (task.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(task.description, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CrmTaskCollectionsPage(taskId: task.id, batchId: batchId, title: task.title),
          ),
        ),
      ),
    );
  }
}

/// ------------------------------
/// NEW: Video Editor status card
/// ------------------------------
class _VideoEditorStatusCard extends StatelessWidget {
  final TaskModel task;
  final TaskRepository taskRepo;
  const _VideoEditorStatusCard({Key? key, required this.task, required this.taskRepo}) : super(key: key);

  DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }

  @override
  Widget build(BuildContext context) {
    final m = task.metrics ?? {};
    final reels = (m['reelCount'] ?? 0).toString();
    final longf = (m['longFormCount'] ?? 0).toString();
    final stories = (m['storyCount'] ?? 0).toString();
    final deadline = _toDate(m['deadline']);

    if (deadline != null &&
        DateTime.now().isAfter(deadline) &&
        task.status.toLowerCase() != 'done' &&
        task.status.toLowerCase() != 'missed') {
      Future.microtask(() => taskRepo.updateTaskStatus(task.id, 'missed'));
    }

    final deadlineTxt = deadline == null ? '' : DateFormat('d MMM').format(deadline);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [kPrimary.withOpacity(0.04), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0,3))],
        border: Border.all(color: const Color(0xFFE8ECEF)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        leading: const Icon(Icons.smart_display, color: kPrimary),
        title: Text(task.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task.description.isNotEmpty) ...[
              Text(task.description, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
            ],
            Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                Text('Reels: $reels'),
                Text('Long form: $longf'),
                Text('Stories: $stories'),
                if (deadlineTxt.isNotEmpty) Text('• Deadline: $deadlineTxt'),
              ],
            ),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => VideoEditorTaskDetailsPage(task: task)),
        ),
      ),
    );
  }
}

/// ------------------------------
/// Generic compact card (no chip)
/// ------------------------------
class _GenericCompactCard extends StatelessWidget {
  final TaskModel task;
  const _GenericCompactCard({Key? key, required this.task}) : super(key: key);

  DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }

  @override
  Widget build(BuildContext context) {
    final m = task.metrics ?? {};
    DateTime? s;
    DateTime? e;

    s = _toDate(m['startDate']) ?? task.taskFrom?.toDate();
    e = _toDate(m['endDate']) ?? task.taskTo?.toDate();

    if (s == null && e == null) s = task.createdAt?.toDate();

    String dateLine = '';
    if (s != null && e != null) {
      dateLine = '${DateFormat('d MMM').format(s)} — ${DateFormat('d MMM').format(e)}';
    } else if (s != null) {
      dateLine = DateFormat('d MMM').format(s);
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [kPrimary.withOpacity(0.03), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0,3))],
        border: Border.all(color: const Color(0xFFE8ECEF)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        leading: dateLine.isEmpty
            ? const Icon(Icons.task, color: kPrimary)
            : Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today, size: 20, color: kPrimary),
            const SizedBox(height: 4),
            Text(dateLine, style: const TextStyle(fontSize: 11)),
          ],
        ),
        title: Text(task.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: task.description.isEmpty ? null : Text(task.description, maxLines: 2, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

/// ------------------------------
/// CRM Collections detail page (admin view)
/// ------------------------------
class CrmTaskCollectionsPage extends StatelessWidget {
  final String taskId;
  final String batchId;
  final String title;
  const CrmTaskCollectionsPage({
    Key? key,
    required this.taskId,
    required this.batchId,
    required this.title,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    final query = fs.collection('tasks').doc(taskId).collection('collections').orderBy('createdAt', descending: true);

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(title),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.centerLeft, end: Alignment.centerRight),
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0,3))],
                border: Border.all(color: const Color(0xFFE8ECEF)),
              ),
              child: ListTile(
                leading: const Icon(Icons.folder),
                title: const Text('Batch', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: _BatchNameInline(batchId: batchId),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: query.snapshots(),
              builder: (ctx, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator(color: kPrimary));
                }
                final docs = snap.data!.docs;
                if (docs.isEmpty) {
                  return const Center(child: Text('No collections recorded yet', style: TextStyle(color: Colors.black54)));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (_, i) {
                    final d = docs[i].data();
                    final name = (d['studentName'] ?? '').toString();
                    final phone = (d['phone'] ?? '').toString();
                    final adv = (d['advance'] ?? 0).toString();
                    final total = (d['total'] ?? 0).toString();
                    final paid = (d['paid'] ?? 0).toString();
                    final pending = (d['pending'] ?? 0).toString();
                    final ts = d['createdAt'];
                    DateTime? when;
                    if (ts is Timestamp) when = ts.toDate();
                    final whenTxt = when == null ? '' : DateFormat('d MMM, h:mm a').format(when);

                    return Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [Colors.white, kPrimary.withOpacity(0.03)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0,3))],
                        border: Border.all(color: const Color(0xFFE8ECEF)),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.person, color: kPrimary),
                        title: Text(name.isEmpty ? 'Unnamed' : name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (phone.isNotEmpty) Text('Phone: $phone'),
                            Text('Advance: $adv  •  Total: $total  •  Paid: $paid  •  Pending: $pending'),
                            if (whenTxt.isNotEmpty) Text(whenTxt, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                          ],
                        ),
                      ),
                    );
                  },
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemCount: docs.length,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// ------------------------------
/// Video Editor details page (admin view)
/// ------------------------------
class VideoEditorTaskDetailsPage extends StatelessWidget {
  final TaskModel task;
  const VideoEditorTaskDetailsPage({Key? key, required this.task}) : super(key: key);

  DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }

  @override
  Widget build(BuildContext context) {
    final m = task.metrics ?? {};
    final videoType = (m['videoType'] ?? '').toString();
    final videoName = (m['videoName'] ?? '').toString();
    final videoDesc = (m['videoDesc'] ?? '').toString();
    final deadline = _toDate(m['deadline']);
    final completedAt = _toDate(m['completedAt']);
    final deadlineTxt = deadline == null ? '—' : DateFormat('d MMM yyyy').format(deadline);
    final completedTxt = completedAt == null ? '' : DateFormat('d MMM yyyy, h:mm a').format(completedAt);

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(task.title),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.centerLeft, end: Alignment.centerRight),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _infoCard(children: [
            _kv('Task Title', task.title),
            if (task.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              _kv('Description', task.description),
            ],
            const SizedBox(height: 6),
            _kv('Deadline', deadlineTxt),
          ]),
          const SizedBox(height: 12),
          _infoCard(children: [
            _kv('Video Type', videoType.isEmpty ? '—' : videoType),
            const SizedBox(height: 6),
            _kv('Video Title', videoName.isEmpty ? '—' : videoName),
            if (videoDesc.isNotEmpty) ...[
              const SizedBox(height: 6),
              _kv('Video Description', videoDesc),
            ],
            if (completedTxt.isNotEmpty) ...[
              const SizedBox(height: 6),
              _kv('Completed At', completedTxt),
            ],
          ]),
        ],
      ),
    );
  }

  Widget _infoCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [kPrimary.withOpacity(0.03), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8ECEF)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0,3))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      ),
    );
  }

  Widget _kv(String k, String v) => RichText(
    text: TextSpan(
      style: const TextStyle(color: Colors.black87, fontSize: 14),
      children: [
        TextSpan(text: '$k: ', style: const TextStyle(fontWeight: FontWeight.w600)),
        TextSpan(text: v),
      ],
    ),
  );
}

/// Small inline batch name widget
class _BatchNameInline extends StatelessWidget {
  final String batchId;
  const _BatchNameInline({required this.batchId});

  @override
  Widget build(BuildContext context) {
    if (batchId.isEmpty) return const Text('—');
    final fs = FirebaseFirestore.instance;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: fs.collection('batches').doc(batchId).snapshots(),
      builder: (_, snap) {
        final name = (snap.data?.data()?['name'] ?? '').toString();
        return Text(name.isEmpty ? batchId : name, style: const TextStyle(fontWeight: FontWeight.w600));
      },
    );
  }
}

/// ------------------------------
/// Admission Students List
/// ------------------------------
class AdmissionStudentsPage extends StatelessWidget {
  final String counsellorUid;
  final String batchId;
  final DateTime monthStart;
  final String title;

  const AdmissionStudentsPage({
    Key? key,
    required this.counsellorUid,
    required this.batchId,
    required this.monthStart,
    required this.title,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 1).subtract(const Duration(seconds: 1));
    final fs = FirebaseFirestore.instance;

    final query = fs
        .collection('admissions')
        .where('counsellorId', isEqualTo: counsellorUid)
        .where('batch', isEqualTo: batchId)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(monthStart))
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(monthEnd))
        .orderBy('createdAt', descending: true);

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(title.isEmpty ? 'Admissions' : title),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.centerLeft, end: Alignment.centerRight),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query.snapshots(),
        builder: (ctx, snap) {
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: kPrimary));
          }

          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('No students yet', style: TextStyle(color: Colors.black54)));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, i) {
              final data = docs[i].data();
              final name = (data['name'] ?? '').toString();
              final phone = (data['phone'] ?? '').toString();
              final ts = (data['createdAt'] is Timestamp) ? (data['createdAt'] as Timestamp).toDate() : null;
              final created = ts == null ? '' : DateFormat('d MMM, hh:mm a').format(ts);

              return ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Center(child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
                ),
                title: Text(name.isEmpty ? 'Unnamed' : name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (phone.isNotEmpty) Text(phone),
                    if (created.isNotEmpty) Text(created, style: const TextStyle(fontSize: 12)),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => SingleStudentPage(studentDoc: docs[i]),
                )),
              );
            },
          );
        },
      ),
    );
  }
}

/// ------------------------------
/// Single Student Details
/// ------------------------------
class SingleStudentPage extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> studentDoc;

  const SingleStudentPage({Key? key, required this.studentDoc}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final m = studentDoc.data();
    final name = (m['name'] ?? '').toString();
    final phone = (m['phone'] ?? '').toString();
    final email = (m['email'] ?? '').toString();
    final remarks = (m['remarks'] ?? '').toString();
    final ts = (m['createdAt'] is Timestamp) ? (m['createdAt'] as Timestamp).toDate() : null;

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(name.isEmpty ? 'Student' : name),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.centerLeft, end: Alignment.centerRight),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name.isEmpty ? 'Unnamed' : name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (phone.isNotEmpty) Row(children: [const Icon(Icons.phone, size: 18), const SizedBox(width: 6), Text(phone)]),
          const SizedBox(height: 8),
          if (email.isNotEmpty) Row(children: [const Icon(Icons.email, size: 18), const SizedBox(width: 6), Text(email)]),
          const SizedBox(height: 12),
          if (ts != null) Text('Joined: ${DateFormat('d MMM yyyy, hh:mm a').format(ts)}'),
          const SizedBox(height: 12),
          if (remarks.isNotEmpty) ...[
            const Text('Remarks', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(remarks),
          ],
        ]),
      ),
    );
  }
}

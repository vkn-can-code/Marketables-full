// lib/pages/create_task.dart
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/task_model.dart';
import '../../state/task_notifier.dart';
import '../../services/employee_repository.dart';
import '../../services/batch_repository.dart';
import '../../models/batch_model.dart';
import '../../state/user_notifier.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const Color kSurface = Color(0xFFF6F7FB);

class CreateTaskPage extends StatefulWidget {
  final String officeId;
  final String createdBy;
  final String roleKey; // e.g. 'Admission Counsellor' or 'Mentor'

  const CreateTaskPage({
    super.key,
    required this.officeId,
    required this.createdBy,
    required this.roleKey,
  });

  @override
  State<CreateTaskPage> createState() => _CreateTaskPageState();
}

class SessionItem {
  final String id;
  final String name;
  final int? sessionNumber;
  SessionItem({required this.id, required this.name, this.sessionNumber});

  factory SessionItem.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    return SessionItem(
      id: d.id,
      name: (data['name'] ?? data['type'] ?? 'Session ${data['sessionNumber'] ?? ''}').toString(),
      sessionNumber: data['sessionNumber'] is int ? data['sessionNumber'] as int : null,
    );
  }
}

class _CreateTaskPageState extends State<CreateTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final EmployeeRepository _employeeRepo = EmployeeRepository();
  final BatchRepository _batchRepo = BatchRepository();

  bool _loadingEmployees = false;
  List<Employee> _employees = [];
  String? _selectedEmployeeUid;

  // Common fields
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();

  // Role-specific controllers
  DateTime? _targetMonth; // (Admission) month picker (stored as first day of month)
  final TextEditingController _monthlyTargetCtrl = TextEditingController(); // Admission
  final TextEditingController _reelCtrl = TextEditingController(); // Video
  final TextEditingController _longFormCtrl = TextEditingController(); // Video
  final TextEditingController _storyCtrl = TextEditingController(); // Video
  DateTime? _videoDeadline; // Video -> NEW
  final TextEditingController _assignSessionNotesCtrl = TextEditingController(); // Mentor notes
  final TextEditingController _batchCtrl = TextEditingController(); // internal label support

  StreamSubscription<List<BatchModel>>? _batchesSub;
  List<BatchModel> _batches = [];
  bool _loadingBatches = false;
  String? _selectedBatchId;

  StreamSubscription<List<QueryDocumentSnapshot<Map<String, dynamic>>>>? _sessionsSub;
  List<SessionItem> _sessions = [];
  bool _loadingSessions = false;
  String? _selectedSessionId;

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _fetchEmployees();
    _subscribeBatchesIfNeeded();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _monthlyTargetCtrl.dispose();
    _reelCtrl.dispose();
    _longFormCtrl.dispose();
    _storyCtrl.dispose();
    _assignSessionNotesCtrl.dispose();
    _batchCtrl.dispose();
    _batchesSub?.cancel();
    _sessionsSub?.cancel();
    super.dispose();
  }

  // -----------------------------------------------------------
  // Fetch Employees
  // -----------------------------------------------------------
  Future<void> _fetchEmployees() async {
    setState(() => _loadingEmployees = true);

    try {
      final position = _mapRoleToPosition(widget.roleKey);

      // clean access through UserNotifier
      final userNotifier = context.read<UserNotifier>();
      final isSuperAdmin = userNotifier.isSuperAdmin;

      final list = await _employeeRepo.fetchEmployees(
        position: position,
        officeId: isSuperAdmin ? null : widget.officeId,  // superadmin sees all offices
        superAdmin: isSuperAdmin,                          // repo internal override
      );

      setState(() => _employees = list);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load employees: $e')),
      );
    } finally {
      setState(() => _loadingEmployees = false);
    }
  }


  String _mapRoleToPosition(String roleKey) {
    switch (roleKey.toLowerCase()) {
      case 'admission counsellor':
      case 'admission counselor':
        return 'admission counsellor';
      case 'mentor':
      case 'mentors':
        return 'mentor';
      case 'crm':
      case 'crm executive':
        return 'crm executive';
      case 'video editor':
        return 'video editor';
      default:
        return roleKey.toLowerCase();
    }
  }



  // -----------------------------------------------------------
  // Batches + Sessions Stream
  // -----------------------------------------------------------
  void _subscribeBatchesIfNeeded() {
    final role = widget.roleKey.toLowerCase();
    if (!(role.contains('admission') || role.contains('mentor') || role.contains('crm'))) {
      return;
    }

    setState(() => _loadingBatches = true);

    final String? officeFilter = (widget.officeId.isNotEmpty && widget.officeId != 'all') ? widget.officeId : null;

    DateTime? _asDate(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v;
      if (v is Timestamp) return v.toDate();
      return DateTime.tryParse(v.toString());
    }

    _batchesSub = _batchRepo.streamAll(officeId: officeFilter).listen((list) {
      final now = DateTime.now();

      // keep only current/future batches, or those with no end date
      final visible = list.where((b) {
        final end = _asDate(b.endDate);
        return end == null || end.isAfter(now);
      }).toList();

      // safe sort by name
      visible.sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));

      if (!mounted) return;
      setState(() {
        _batches = visible;
        _loadingBatches = false;
      });
    }, onError: (err) {
      if (!mounted) return;
      setState(() => _loadingBatches = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load batches: $err')),
      );
    });
  }

  Future<void> _onBatchChanged(String? batchId) async {
    setState(() {
      _selectedBatchId = batchId;
      _sessions = [];
      _selectedSessionId = null;
      _batchCtrl.text = _batchNameOrEmpty(batchId);
    });

    _sessionsSub?.cancel();
    if (batchId == null || batchId.isEmpty) return;

    setState(() => _loadingSessions = true);

    _sessionsSub = _batchRepo.streamSessions(batchId).listen((docs) {
      setState(() {
        _sessions = docs.map((d) => SessionItem.fromDoc(d)).toList();
        _loadingSessions = false;
      });
    }, onError: (err) {
      if (!mounted) return;
      setState(() => _loadingSessions = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load sessions: $err')),
      );
    });
  }

  String _batchNameOrEmpty(String? batchId) {
    if (batchId == null || batchId.isEmpty) return '';
    final idx = _batches.indexWhere((b) => b.id == batchId);
    return idx >= 0 ? (_batches[idx].name ?? '') : '';
  }

  // -----------------------------------------------------------
  // Month picker (Admission Counsellor)
  // -----------------------------------------------------------
  Future<void> _pickTargetMonth() async {
    final now = DateTime.now();
    final initial = _targetMonth ?? DateTime(now.year, now.month, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 2, 1),
      lastDate: DateTime(now.year + 3, 12),
      helpText: 'Select Target Month',
    );
    if (picked != null) {
      setState(() {
        _targetMonth = DateTime(picked.year, picked.month, 1);
      });
    }
  }

  // Video deadline picker (NEW)
  Future<void> _pickVideoDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _videoDeadline ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: 'Select Deadline',
    );
    if (picked != null) {
      setState(() => _videoDeadline = picked);
    }
  }

  // -----------------------------------------------------------
  // Build Metrics + Submit
  // -----------------------------------------------------------
  Map<String, dynamic> _buildMetricsForRole() {
    final metrics = <String, dynamic>{};
    final role = widget.roleKey.toLowerCase();

    if (role.contains('admission')) {
      if (_targetMonth != null) {
        metrics['targetMonth'] = Timestamp.fromDate(_targetMonth!); // normalized to 1st
      }
      metrics['monthlyTarget'] = int.tryParse(_monthlyTargetCtrl.text.trim()) ?? 0;
      if (_selectedBatchId != null) metrics['batchId'] = _selectedBatchId;
    } else if (role.contains('video')) {
      metrics['reelCount'] = int.tryParse(_reelCtrl.text.trim()) ?? 0;
      metrics['longFormCount'] = int.tryParse(_longFormCtrl.text.trim()) ?? 0;
      metrics['storyCount'] = int.tryParse(_storyCtrl.text.trim()) ?? 0;
      if (_videoDeadline != null) {
        metrics['deadline'] = Timestamp.fromDate(_videoDeadline!);
      }
    } else if (role.contains('mentor')) {
      // Save full mentor details for downstream pages
      final session = _sessions.firstWhere(
            (s) => s.id == _selectedSessionId,
        orElse: () => SessionItem(id: _selectedSessionId ?? '', name: ''),
      );
      metrics['batchId'] = _selectedBatchId;
      metrics['sessionId'] = _selectedSessionId;
      metrics['sessionName'] = session.name; // cached name for quick rendering
      metrics['notes'] = _assignSessionNotesCtrl.text.trim();
    } else if (role.contains('crm')) {
      metrics['batchId'] = _selectedBatchId;
    }

    return metrics;
  }

  Future<void> _onSubmit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    if (_selectedEmployeeUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an assignee.')),
      );
      return;
    }

    // Admission Counsellor required fields
    if (widget.roleKey.toLowerCase().contains('admission')) {
      if (_selectedBatchId == null || _selectedBatchId!.isEmpty || _targetMonth == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Batch and Target Month are required.')),
        );
        return;
      }
    }

    // Mentor required fields
    if (widget.roleKey.toLowerCase().contains('mentor')) {
      if (_selectedBatchId == null || _selectedBatchId!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a batch.')),
        );
        return;
      }
      if (_selectedSessionId == null || _selectedSessionId!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a session.')),
        );
        return;
      }
    }

    setState(() => _submitting = true);

    final metrics = _buildMetricsForRole();
    final task = TaskModel(
      id: '',
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      assignedTo: _selectedEmployeeUid!,
      assignedBy: widget.createdBy,
      officeId: widget.officeId,
      role: widget.roleKey,
      metrics: metrics,
      feedback: null,
      // Priority & Difficulty removed from UI; keep defaults for storage
      priority: 'medium',
      difficulty: 'normal',
      status: 'todo',
      createdAt: null,
      // If a video deadline is chosen, also set taskTo so list tiles with date ranges work.
      taskFrom: null,
      taskTo: _videoDeadline != null ? Timestamp.fromDate(_videoDeadline!) : null,
      approvedBy: null,
      approvedAt: null,
      reassignmentHistory: null,
      subMentor: null,
      bonusAllocated: 0,
    );

    final notifier = Provider.of<TaskNotifier?>(context, listen: false);

    try {
      final ok = await notifier!.createTask(task);

      if (ok) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task created successfully')),
        );
        Navigator.of(context).pop();
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: ${notifier.lastError}')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // -----------------------------------------------------------
  // UI Helpers
  // -----------------------------------------------------------
  InputDecoration _dec(String label, {IconData? icon, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null ? Icon(icon, color: kPrimary) : null,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE6E8EF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: kPrimary, width: 1.2),
      ),
    );
  }

  Widget _sectionCard(Widget child) {
    // subtle gradient so card still reads as white but has a light left tint
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [kPrimary.withOpacity(0.03), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(color: const Color(0xFFEFF2F7)),
      ),
      padding: const EdgeInsets.all(14),
      child: child,
    );
  }

  // -----------------------------------------------------------
  // UI: Role Specific Fields
  // -----------------------------------------------------------
  Widget _roleSpecificFields() {
    final role = widget.roleKey.toLowerCase();

    if (role.contains('admission')) {
      final monthLabel = _targetMonth == null
          ? 'Target Month'
          : '${_targetMonth!.year}-${_targetMonth!.month.toString().padLeft(2, '0')}';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _loadingBatches
              ? const Center(child: CircularProgressIndicator())
              : DropdownButtonFormField<String>(
            value: _selectedBatchId,
            decoration: _dec('Select Batch', icon: Icons.how_to_vote),
            items: _batches.map((b) => DropdownMenuItem(value: b.id, child: Text(b.name ?? ''))).toList(),
            onChanged: (v) => _onBatchChanged(v),
            validator: (v) => (v == null || v.isEmpty) ? 'Select a batch' : null,
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickTargetMonth,
            child: InputDecorator(
              decoration: _dec('Target Month', icon: Icons.calendar_today, hint: 'Tap to select'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.0),
                child: Text(
                  monthLabel,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _monthlyTargetCtrl,
            decoration: _dec('Monthly Target', icon: Icons.numbers),
            keyboardType: TextInputType.number,
          ),
        ],
      );
    }

    if (role.contains('video')) {
      final deadlineLabel = _videoDeadline == null ? 'Select' : DateFormat('d MMM yyyy').format(_videoDeadline!);

      return Column(
        children: [
          TextFormField(
            controller: _reelCtrl,
            decoration: _dec('Reel Count', icon: Icons.movie_filter_outlined),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _longFormCtrl,
            decoration: _dec('Long Form Count', icon: Icons.video_file_outlined),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _storyCtrl,
            decoration: _dec('Story Count', icon: Icons.auto_stories_outlined),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickVideoDeadline,
            child: InputDecorator(
              decoration: _dec('Deadline', icon: Icons.event_available, hint: 'Tap to select'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(deadlineLabel, style: Theme.of(context).textTheme.bodyLarge),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (role.contains('mentor')) {
      return Column(
        children: [
          _loadingBatches
              ? const Center(child: CircularProgressIndicator())
              : DropdownButtonFormField<String>(
            value: _selectedBatchId,
            decoration: _dec('Assign Batch', icon: Icons.assignment_turned_in_outlined),
            items: _batches.map((b) => DropdownMenuItem(value: b.id, child: Text(b.name ?? ''))).toList(),
            onChanged: (v) => _onBatchChanged(v),
            validator: (v) => (v == null || v.isEmpty) ? 'Select a batch' : null,
          ),
          const SizedBox(height: 12),
          _loadingSessions
              ? const Center(child: CircularProgressIndicator())
              : DropdownButtonFormField<String>(
            value: _selectedSessionId,
            decoration: _dec('Assign Session', icon: Icons.event_note_outlined),
            items: _sessions.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
            onChanged: (v) => setState(() => _selectedSessionId = v),
            validator: (v) => (v == null || v.isEmpty) ? 'Select a session' : null,
          ),
          // optional notes (left commented as original)
        ],
      );
    }

    if (role.contains('crm')) {
      return Column(
        children: [
          _loadingBatches
              ? const Center(child: CircularProgressIndicator())
              : DropdownButtonFormField<String>(
            value: _selectedBatchId,
            decoration: _dec('Select Batch', icon: Icons.how_to_vote),
            items: _batches.map((b) => DropdownMenuItem(value: b.id, child: Text(b.name ?? ''))).toList(),
            onChanged: (v) => _onBatchChanged(v),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  // -----------------------------------------------------------
  // Build UI
  // -----------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.centerLeft, end: Alignment.centerRight),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Create New Task',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
            children: [
              _sectionCard(
                Column(
                  children: [
                    TextFormField(
                      readOnly: true,
                      initialValue: widget.roleKey,
                      decoration: _dec('Employee Type', icon: Icons.badge_outlined),
                    ),
                    const SizedBox(height: 12),
                    _loadingEmployees
                        ? const Center(child: CircularProgressIndicator(color: kPrimary))
                        : DropdownButtonFormField<String>(
                      value: _selectedEmployeeUid,
                      decoration: _dec('Assign To', icon: Icons.person_search_outlined),
                      items: _employees.map((e) => DropdownMenuItem(value: e.uid, child: Text(e.name))).toList(),
                      onChanged: (v) => setState(() => _selectedEmployeeUid = v),
                      validator: (v) => (v == null || v.isEmpty) ? 'Select an employee' : null,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              _sectionCard(_roleSpecificFields()),

              const SizedBox(height: 12),

              _sectionCard(
                Column(
                  children: [
                    TextFormField(
                      controller: _titleCtrl,
                      decoration: _dec('Task Title', icon: Icons.title),
                      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descCtrl,
                      maxLines: 3,
                      decoration: _dec('Task Description', icon: Icons.notes),
                    ),
                    const SizedBox(height: 12),
                    // Priority & Difficulty REMOVED from UI (kept defaults in storage)
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Gradient full-width submit button (elongated)
              _gradientButton(
                text: _submitting ? 'Creating...' : 'Create Task',
                icon: Icons.check,
                onPressed: _submitting ? null : _onSubmit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gradientButton({required String text, required IconData icon, VoidCallback? onPressed}) {
    const borderRadius = 14.0;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark]),
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [BoxShadow(color: kPrimaryDark.withOpacity(0.18), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white),
        label: Text(text, style: const TextStyle(fontSize: 16, color: Colors.white)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(borderRadius)),
          minimumSize: const Size(double.infinity, 48),
        ),
      ),
    );
  }
}

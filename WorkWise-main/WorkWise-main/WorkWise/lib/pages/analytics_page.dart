// lib/pages/analytics_page.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// ✅ Correct imports (kept original widgets)
import '../widgets/admissions_target_vs_actual.dart';
import '../widgets/mentor_scheduled_completed_missed.dart';
import '../widgets/editor_scheduled_completed_missed.dart';
import '../widgets/crm_collected_vs_pending.dart';

// Added constants to match the UsersListScreen styling
const Color kPrimary = Color.fromARGB(255, 29, 73, 145);
const Color kPrimaryDark = Color(0xFF0E2A57);

class AnalyticsPage extends StatefulWidget {
  final String currentUserId;
  final String? selectedUserId;
  final bool showLeaderboard;
  final String? selectedUserName;

  const AnalyticsPage({
    Key? key,
    required this.currentUserId,
    this.selectedUserId,
    this.showLeaderboard = false,
    this.selectedUserName,
  }) : super(key: key);

  factory AnalyticsPage.forSelf(String uid) =>
      AnalyticsPage(currentUserId: uid, showLeaderboard: false);

  factory AnalyticsPage.forEmployee({
    required String adminUid,
    required String employeeUid,
    String? employeeName,
  }) =>
      AnalyticsPage(
        currentUserId: adminUid,
        selectedUserId: employeeUid,
        selectedUserName: employeeName,
        showLeaderboard: true,
      );

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  bool _loading = false;

  Map<String, dynamic>? _myMetrics;


  String? _targetPosition;
  String? _targetRole;

  String get _targetUid => widget.selectedUserId ?? widget.currentUserId;

  @override
  void initState() {
    super.initState();
    _refreshAll();
  }

  Future<void> _refreshAll() async {
    setState(() => _loading = true);
    try {
      final posRole = await _loadTargetPositionAndRole(_targetUid);

      final myMetrics = await _computeUserMetrics(_targetUid);

      if (!mounted) return;
      setState(() {
        _targetPosition = posRole['position'];
        _targetRole = posRole['role'];
        _myMetrics = myMetrics;
      });
    } catch (e, st) {
      debugPrint('Analytics error: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load analytics: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Return a map with optional position & role (null if not present)
  Future<Map<String, String?>> _loadTargetPositionAndRole(String uid) async {
    final snap = await _fs.collection('users').doc(uid).get();
    if (!snap.exists) return {'position': null, 'role': null};
    final m = snap.data() as Map<String, dynamic>;
    final pos = (m['position'] ?? '').toString().trim();
    final role = (m['role'] ?? '').toString().trim();
    return {'position': pos.isEmpty ? null : pos, 'role': role.isEmpty ? null : role};
  }

  DateTime? _toDateTime(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    if (v is String) {
      try {
        return DateTime.parse(v);
      } catch (_) {}
    }
    return null;
  }

  Future<Map<String, dynamic>> _computeUserMetrics(String uid) async {
    final q = await _fs.collection('tasks').where('assignedTo', isEqualTo: uid).get();
    final docs = q.docs;
    final assigned = docs.length;

    final completedDocs = docs.where((d) {
      final data = d.data() as Map<String, dynamic>;
      final status = (data['status'] ?? '').toString().toLowerCase();
      return status == 'completed' || status == 'done';
    }).toList();

    final completed = completedDocs.length;
    int overdueCount = 0;
    double totalCompletionHours = 0.0;
    int completionDurCount = 0;

    for (final d in completedDocs) {
      final data = d.data() as Map<String, dynamic>;
      final createdAt = _toDateTime(data['createdAt']);
      final completedAt = _toDateTime(data['completedAt']);
      final dueDate = _toDateTime(data['dueDate']);

      if (createdAt != null && completedAt != null) {
        totalCompletionHours += completedAt.difference(createdAt).inSeconds / 3600.0;
        completionDurCount += 1;
      }
      if (dueDate != null && completedAt != null && completedAt.isAfter(dueDate)) {
        overdueCount += 1;
      }
    }

    final avgHours = completionDurCount == 0 ? 0.0 : totalCompletionHours / completionDurCount;
    final completionRate = assigned == 0 ? 0.0 : (completed / assigned) * 100.0;
    final overdueRate = completed == 0 ? 0.0 : (overdueCount / completed) * 100.0;
    final performanceScore = 0.6 * completionRate + 0.4 * (100.0 - overdueRate);

    final activeDays = <String>{};
    for (final d in completedDocs) {
      final completedAt = _toDateTime((d.data() as Map<String, dynamic>)['completedAt']);
      if (completedAt != null) {
        activeDays.add('${completedAt.year}-${completedAt.month}-${completedAt.day}');
      }
    }

    return {
      'uid': uid,
      'assignedTasks': assigned,
      'completedTasks': completed,
      'completionRate': double.parse(completionRate.toStringAsFixed(2)),
      'avgCompletionTimeHours': double.parse(avgHours.toStringAsFixed(2)),
      'overdueTasks': overdueCount,
      'overdueRatePercent': double.parse(overdueRate.toStringAsFixed(2)),
      'performanceScore': double.parse(performanceScore.toStringAsFixed(2)),
      'activeDays': activeDays.length,
    };
  }

  Widget _metricCard(String title, String value) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildMyMetrics() {
    final data = _myMetrics;
    if (data == null) return const SizedBox.shrink();

    final titles = [
      'Assigned',
      'Completed',
      'Completion Rate',
      'Avg Completion Time',
      'Overdue',
      'Performance Score'
    ];
    final values = [
      '${data['assignedTasks']}',
      '${data['completedTasks']}',
      '${data['completionRate']} %',
      '${data['avgCompletionTimeHours']} hrs',
      '${data['overdueTasks']}',
      '${data['performanceScore']}'
    ];

    // compute a responsive childAspectRatio so card height stays reasonable
    final width = MediaQuery.of(context).size.width;
    const horizontalPadding = 12.0 * 2; // matches outer padding
    const gridSpacing = 8.0; // crossAxisSpacing
    final usableWidth = width - horizontalPadding - gridSpacing;
    final cardWidth = usableWidth / 2; // two columns
    const desiredCardHeight = 92.0; // tweak this if you want smaller/larger cards
    final childAspectRatio = cardWidth / desiredCardHeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Performance', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: titles.length,
          itemBuilder: (context, i) {
            return _metricCardResponsive(titles[i], values[i]);
          },
        ),
        const SizedBox(height: 8),
        Text('Active Days (days with ≥1 completed task): ${data['activeDays']}'),
      ],
    );
  }

  // responsive metric card: gives the value Text room and prevents overflow
  Widget _metricCardResponsive(String title, String value) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
            const SizedBox(height: 6),
            // allow value to shrink/wrap instead of forcing the card to grow
            Flexible(
              child: Text(
                value,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _isAdmissions {
    final pos = (_targetPosition ?? '').toLowerCase();
    final role = (_targetRole ?? '').toLowerCase();
    return pos.contains('admission') || role.contains('admission');
  }

  bool get _isMentor {
    final pos = (_targetPosition ?? '').toLowerCase();
    final role = (_targetRole ?? '').toLowerCase();
    return pos.contains('mentor') || role.contains('mentor');
  }

  bool get _isEditor {
    final pos = (_targetPosition ?? '').toLowerCase();
    final role = (_targetRole ?? '').toLowerCase();
    return pos.contains('editor') || pos.contains('video') || role.contains('editor') || role.contains('video');
  }

  bool get _isCrm {
    final pos = (_targetPosition ?? '').toLowerCase();
    final role = (_targetRole ?? '').toLowerCase();
    return pos.contains('crm') || role.contains('crm');
  }

  @override
  Widget build(BuildContext context) {
    final viewingSomeoneElse = widget.selectedUserId != null;
    final title = viewingSomeoneElse
        ? (widget.selectedUserName == null
        ? 'Employee Analytics'
        : 'Analytics — ${widget.selectedUserName}')
        : 'My Analytics';

    // compute bottom padding dynamically to avoid overflow (keyboard / gesture nav / bottom bars)
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final combinedBottom = bottomInset + bottomPadding + 24.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _refreshAll,
            tooltip: 'Refresh analytics',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _refreshAll,
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (viewingSomeoneElse)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      'Viewing: ${widget.selectedUserName ?? 'Employee'} • Position: ${_targetPosition ?? (_targetRole ?? '—')}',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),

                // Summary tiles
                _buildMyMetrics(),

                // SHOW ONLY RELEVANT ROLE CHART(S)
                if (_isAdmissions) ...[
                  const SizedBox(height: 12),
                  AdmissionsTargetVsActual(userId: _targetUid),
                ],
                if (_isMentor) ...[
                  const SizedBox(height: 12),
                  MentorScheduledCompletedMissed(userId: _targetUid),
                ],
                if (_isEditor) ...[
                  const SizedBox(height: 12),
                  EditorScheduledCompletedMissed(userId: _targetUid),
                ],
                if (_isCrm) ...[
                  const SizedBox(height: 12),
                  CrmCollectedVsPending(userId: _targetUid),
                ],

                if (!_isAdmissions && !_isMentor && !_isEditor && !_isCrm) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No role-specific analytics available for position: ${_targetPosition ?? (_targetRole ?? 'Unknown')}',
                      ),
                    ),
                  )
                ],

                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// lib/services/task_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task_model.dart';

class TaskRepository {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  Stream<List<TaskModel>> streamTasksForUser(String uid, {String? statusFilter}) {
    Query q = _fs.collection('tasks').where('assignedTo', isEqualTo: uid).orderBy('createdAt', descending: true);
    if (statusFilter != null && statusFilter.isNotEmpty) {
      q = q.where('status', isEqualTo: statusFilter);
    }
    return q.snapshots().map((snap) => snap.docs.map((d) => TaskModel.fromDoc(d)).toList());
  }

  Future<void> createTask(TaskModel t) async {
    await _fs.collection('tasks').add(t.toMap());
  }

  Future<void> updateTaskStatus(String taskId, String status) async {
    await _fs.collection('tasks').doc(taskId).update({'status': status});
  }

  Future<TaskModel?> fetchTask(String id) async {
    final snap = await _fs.collection('tasks').doc(id).get();
    if (!snap.exists) return null;
    return TaskModel.fromDoc(snap);
  }

  // Admin flows:

  Stream<List<TaskModel>> streamTasksByOffice({required String officeId, String? statusFilter}) {
    Query q = _fs.collection('tasks').where('officeId', isEqualTo: officeId).orderBy('createdAt', descending: true);
    if (statusFilter != null && statusFilter.isNotEmpty) q = q.where('status', isEqualTo: statusFilter);
    return q.snapshots().map((snap) => snap.docs.map((d) => TaskModel.fromDoc(d)).toList());
  }

  Stream<List<TaskModel>> streamTasksAllOffices({String? statusFilter}) {
    Query q = _fs.collection('tasks').orderBy('createdAt', descending: true);
    if (statusFilter != null && statusFilter.isNotEmpty) q = q.where('status', isEqualTo: statusFilter);
    return q.snapshots().map((snap) => snap.docs.map((d) => TaskModel.fromDoc(d)).toList());
  }

  Future<void> approveTask({
    required String taskId,
    required String approvedBy,
    String? adminFeedback,
  }) async {
    final data = {
      'status': 'approved',
      'approvedBy': approvedBy,
      'approvedAt': FieldValue.serverTimestamp(),
    };
    if (adminFeedback != null) data['feedback'] = adminFeedback;
    await _fs.collection('tasks').doc(taskId).update(data);
  }

  Future<void> sendBackToInProgress(String taskId, {String? note}) async {
    final data = {
      'status': 'inprogress',
      'approvedBy': null,
      'approvedAt': null,
    };
    if (note != null) data['feedback'] = note;
    await _fs.collection('tasks').doc(taskId).update(data);
  }

  Future<void> addOrUpdateFeedback(String taskId, String feedback) async {
    await _fs.collection('tasks').doc(taskId).update({'feedback': feedback});
  }

  // -----------------------
  // New helpers for spec
  // -----------------------

  /// Record an admission and update counters for counsellor (atomic batch).
  Future<void> recordAdmission({
    required String counsellorId,
    required String name,
    required String phone,
    required String batch,
    required int advanceAmount,
    required String leadSource,
    required bool isOffline,
  }) async {
    final batchWrite = _fs.batch();

    // Admission doc
    final admRef = _fs.collection('admissions').doc();
    batchWrite.set(admRef, {
      'name': name,
      'phone': phone,
      'batch': batch,
      'advanceAmount': advanceAmount,
      'leadSource': leadSource,
      'counsellorId': counsellorId,
      'isOffline': isOffline,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Try to update a relevant task's metrics if exists; else update user summary
    final tasksSnap = await _fs
        .collection('tasks')
        .where('assignedTo', isEqualTo: counsellorId)
        .where('role', isEqualTo: 'Admission Counsellor')
        .limit(1)
        .get();

    if (tasksSnap.docs.isNotEmpty) {
      final tdoc = tasksSnap.docs.first.reference;
      final fieldToIncrement = isOffline ? 'metrics.offlineAdmissions' : 'metrics.onlineAdmissions';
      batchWrite.update(tdoc, {
        fieldToIncrement: FieldValue.increment(1),
        'metrics.weeklyAchieved': FieldValue.increment(1),
      });
    } else {
      final userRef = _fs.collection('users').doc(counsellorId);
      final userField = isOffline ? 'summary.offlineAdmissions' : 'summary.onlineAdmissions';
      batchWrite.set(userRef, {userField: FieldValue.increment(1)}, SetOptions(merge: true));
    }

    await batchWrite.commit();
  }

  /// Reassign a session / task to a sub-mentor and record history.
  Future<void> reassignSession({
    required String taskId,
    required String originalMentorId,
    required String subMentorId,
    required String reason,
    required String adminId,
  }) async {
    final historyEntry = {
      'from': originalMentorId,
      'to': subMentorId,
      'reason': reason,
      'date': FieldValue.serverTimestamp(),
      'by': adminId,
    };
    await _fs.collection('tasks').doc(taskId).update({
      'subMentor': subMentorId,
      'reassignmentHistory': FieldValue.arrayUnion([historyEntry]),
    });
  }

  /// Increment weekly achieved counter on a task.
  Future<void> incrementWeeklyAchieved(String taskId, {int by = 1}) {
    return _fs.collection('tasks').doc(taskId).update({'metrics.weeklyAchieved': FieldValue.increment(by)});
  }

  /// Allocate a bonus for a task (increments bonusAllocated and records timestamp).
  Future<void> allocateBonusForTask(String taskId, int bonusAmount, {String? allocatedBy, String? reason}) async {
    // Make the map type explicit so we can add optional fields later.
    final Map<String, dynamic> data = {
      'bonusAllocated': FieldValue.increment(bonusAmount),
      'bonusAllocatedAt': FieldValue.serverTimestamp(),
    };

    if (allocatedBy != null) data['bonusAllocatedBy'] = allocatedBy;
    if (reason != null) data['bonusReason'] = reason;

    await _fs.collection('tasks').doc(taskId).update(data);

    // Optionally write to bonuses history collection
    final bRef = _fs.collection('bonuses').doc();
    final taskSnap = await _fs.collection('tasks').doc(taskId).get();
    final assignedTo = (taskSnap.exists && taskSnap.data() != null) ? (taskSnap.data()!['assignedTo'] ?? '') : '';
    await bRef.set({
      'taskId': taskId,
      'amount': bonusAmount,
      'to': assignedTo,
      'allocatedBy': allocatedBy ?? '',
      'reason': reason ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }


  /// Utility: returns a map keyed by 'YYYY-M-D' -> count for admissions by counsellor for the given month.
  Future<Map<String, int>> dailyAdmissionsCountForMonth(String counsellorId, DateTime month) async {
    final start = DateTime(month.year, month.month, 1);
    final end = (month.month < 12)
        ? DateTime(month.year, month.month + 1, 1).subtract(const Duration(seconds: 1))
        : DateTime(month.year + 1, 1, 1).subtract(const Duration(seconds: 1));

    final snap = await _fs
        .collection('admissions')
        .where('counsellorId', isEqualTo: counsellorId)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    final counts = <String, int>{};
    for (final d in snap.docs) {
      final data = d.data();
      final ts = (data['createdAt'] is Timestamp) ? (data['createdAt'] as Timestamp).toDate() : DateTime.now();
      final key = '${ts.year}-${ts.month}-${ts.day}';
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return counts;
  }
}

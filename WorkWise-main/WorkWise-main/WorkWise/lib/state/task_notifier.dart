// lib/state/task_notifier.dart
import 'package:flutter/foundation.dart';
import '../models/task_model.dart';
import '../services/task_repository.dart';

class TaskNotifier extends ChangeNotifier {
  final TaskRepository _repo;

  List<TaskModel> tasks = [];
  bool loading = false;
  String? lastError;

  TaskNotifier(this._repo);

  /// Create a new task
  Future<bool> createTask(TaskModel task) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      await _repo.createTask(task);
      loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      lastError = e.toString();
      loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Update a task's status
  Future<bool> updateTaskStatus(String taskId, String status) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      await _repo.updateTaskStatus(taskId, status);
      loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      lastError = e.toString();
      loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Live stream of tasks for a user (UI should listen with StreamBuilder)
  Stream<List<TaskModel>> streamTasksForUser(String uid, {String? statusFilter}) {
    return _repo.streamTasksForUser(uid, statusFilter: statusFilter);
  }

  /// One-shot refresh to populate [tasks] list (e.g., pull-to-refresh)
  Future<void> refreshTasksForUser(String uid, {String? statusFilter}) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      final stream = _repo.streamTasksForUser(uid, statusFilter: statusFilter);
      tasks = await stream.first;
    } catch (e) {
      lastError = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Admin approves a task
  Future<bool> approveTaskAsAdmin({
    required String taskId,
    required String adminUid,
    String? feedback,
  }) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      await _repo.approveTask(
        taskId: taskId,
        approvedBy: adminUid,
        adminFeedback: feedback,
      );
      loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      lastError = e.toString();
      loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Move a task back to in-progress with optional note
  Future<bool> sendBackToInProgress({required String taskId, String? note}) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      await _repo.sendBackToInProgress(taskId, note: note);
      loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      lastError = e.toString();
      loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Add or update feedback on a task
  Future<bool> addFeedback({required String taskId, required String feedback}) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      await _repo.addOrUpdateFeedback(taskId, feedback);
      loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      lastError = e.toString();
      loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Clear local state (useful for logout)
  void clear() {
    tasks = [];
    lastError = null;
    loading = false;
    notifyListeners();
  }

  /// Preferred logout/reset hook to stay consistent with other notifiers
  /// Made async so callers can `await context.read<TaskNotifier>().stop()`.
  Future<void> stop() async => clear();

  @override
  void dispose() {
    // call stop() without awaiting (dispose cannot be async)
    stop();
    super.dispose();
  }
}

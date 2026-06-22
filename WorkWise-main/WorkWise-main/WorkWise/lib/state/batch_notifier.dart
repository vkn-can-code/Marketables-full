// lib/state/batch_notifier.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/batch_model.dart';
import '../services/batch_repository.dart';

class BatchNotifier extends ChangeNotifier {
  final BatchRepository _repo;
  String? lastError;
  bool loading = false;

  BatchNotifier(this._repo);

  /// Reset local state (use on logout/app reset).
  /// Made async so callers can await cleanup consistently.
  Future<void> stop() async {
    lastError = null;
    loading = false;
    // If you later add local caches like `List<BatchModel> _batches`, clear them here.
    notifyListeners();
  }

  /// Create a new batch. 'level' remains a parameter for compatibility.
  Future<bool> createBatch({
    required String name,
    required String type, // "Offline" | "Online Beginner" | "Online Advanced"
    required String level,
    required String officeId,
    required DateTime startDate,
    required DateTime endDate,
    required int totalSessions,
  }) async {
    // Basic validations
    if (name.trim().isEmpty) {
      lastError = 'Batch name is required';
      notifyListeners();
      return false;
    }
    if (totalSessions <= 0) {
      lastError = 'Total sessions must be greater than 0';
      notifyListeners();
      return false;
    }
    if (!endDate.isAfter(startDate)) {
      lastError = 'End date must be after start date';
      notifyListeners();
      return false;
    }

    loading = true;
    lastError = null;
    notifyListeners();
    try {
      final id = const Uuid().v4();
      final batch = BatchModel(
        id: id,
        name: name.trim(),
        type: type,
        level: level,
        startDate: startDate,
        endDate: endDate,
        totalSessions: totalSessions,
        officeId: officeId,
        sessions: const [], // start empty to satisfy List<BatchSession>
      );
      await _repo.createBatch(batch);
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

  Future<void> deleteBatch(String batchId) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      await _repo.deleteBatch(batchId);
    } catch (e) {
      lastError = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<BatchModel?> fetch(String id) => _repo.fetchById(id);

  Stream<List<BatchModel>> streamAll({String? officeId}) =>
      _repo.streamAll(officeId: officeId);

  // session helpers
  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamSessionsRaw(String batchId) =>
      _repo.streamSessions(batchId);

  Future<void> createOrUpdateSession({
    required String batchId,
    String? sessionId,
    required int sessionNumber,
    required String topic,
    DateTime? date,
    String? time,
  }) async {
    if (sessionNumber <= 0) {
      throw ArgumentError('sessionNumber must be > 0');
    }
    final id = sessionId ?? const Uuid().v4();
    final payload = <String, dynamic>{
      'sessionNumber': sessionNumber,
      'topic': topic.trim(),
      'date': date == null ? null : Timestamp.fromDate(date),
      'time': time,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _repo.createOrUpdateSession(batchId, id, payload);
  }

  Future<void> deleteSession(String batchId, String sessionId) async {
    await _repo.deleteSession(batchId, sessionId);
  }

  @override
  void dispose() {
    // nothing to cancel (no subs held here), but keep symmetry with other notifiers
    super.dispose();
  }
}

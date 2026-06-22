// lib/services/batch_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/batch_model.dart';
import 'dart:async';


class BatchRepository {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;
  CollectionReference get _col => _fs.collection('batches');

  Future<String> createBatch(BatchModel batch) async {
    final doc = await _col.add(batch.toMap());
    return doc.id;
  }

  Future<void> updateBatch(String id, Map<String, dynamic> data) async {
    await _col.doc(id).set(data, SetOptions(merge: true));
  }

  Future<void> deleteBatch(String id) async {
    // delete sessions subcollection as well (cascade) - simple approach:
    final sessions = await _col.doc(id).collection('sessions').get();
    final batch = _fs.batch();
    for (final d in sessions.docs) batch.delete(d.reference);
    batch.delete(_col.doc(id));
    await batch.commit();
  }

  Stream<List<BatchModel>> streamAll({String? officeId}) {
    Query q = _col.orderBy('startDate', descending: false);
    if (officeId != null && officeId.isNotEmpty) {
      q = q.where('officeId', isEqualTo: officeId);
    }
    return q.snapshots().map((s) => s.docs.map((d) => BatchModel.fromDoc(d)).toList());
  }

  Future<BatchModel?> fetchById(String id) async {
    final snap = await _col.doc(id).get();
    if (!snap.exists) return null;
    return BatchModel.fromDoc(snap);
  }

  // sessions subcollection helpers
  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamSessions(String batchId) {
    return _col
        .doc(batchId)
        .collection('sessions')
        .orderBy('sessionNumber')
        .snapshots()
        .map((s) => s.docs);
  }

  Future<void> createOrUpdateSession(String batchId, String sessionId, Map<String, dynamic> payload) async {
    final ref = _col.doc(batchId).collection('sessions').doc(sessionId);
    await ref.set(payload, SetOptions(merge: true));
  }

  Future<void> deleteSession(String batchId, String sessionId) async {
    await _col.doc(batchId).collection('sessions').doc(sessionId).delete();
  }
}

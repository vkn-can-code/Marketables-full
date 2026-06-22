// lib/services/office_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class OfficeRepository {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  /// Strongly-typed collection reference so Firestore generics line up.
  CollectionReference<Map<String, dynamic>> get _col =>
      _fs.collection('offices');

  /// Create an office and return the new document id.
  /// Saves a business-friendly `officeId` field (e.g. "office1") in the doc.
  Future<String> createOffice({
    required String name,
    required String address,
    required String manager,
    required String managerMail,
    required String officeId,
  }) async {
    final docRef = await _col.add({
      'name': name,
      'address': address,
      'manager': manager,
      'managerMail': managerMail,
      'officeId': officeId,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// ✅ UPDATE OFFICE
  Future<void> updateOffice({
    required String docId,
    required String name,
    required String address,
    required String manager,
    required String managerMail,
    required String officeId,
  }) async {
    await _col.doc(docId).update({
      'name': name,
      'address': address,
      'manager': manager,
      'managerMail': managerMail,
      'officeId': officeId,
      'updatedAt': FieldValue.serverTimestamp(), // optional but clean
    });
  }


  Future<void> deleteOffice(String docId) async {
    await _col.doc(docId).delete();
  }

  /// Assign a list of users to the given business officeId.
  /// Uses batched writes and pages to avoid exceeding the 500-op batch limit.
  Future<void> assignUsersToOffice({
    required List<String> userIds,
    required String officeIdValue,
  }) async {
    if (userIds.isEmpty) return;

    const int pageSize = 450; // safe margin below 500

    for (var i = 0; i < userIds.length; i += pageSize) {
      final end =
      (i + pageSize < userIds.length) ? i + pageSize : userIds.length;

      final batch = _fs.batch();

      for (var j = i; j < end; j++) {
        final uid = userIds[j];
        final ref = _fs.collection('users').doc(uid);

        batch.set(
          ref,
          {'officeId': officeIdValue},
          SetOptions(merge: true),
        );
      }

      await batch.commit();
    }
  }

  /// Stream all offices (ordered by name).
  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamOffices() {
    return _col
        .orderBy('name')
        .snapshots()
        .map((snap) => snap.docs);
  }

  /// One-shot list of offices mapped to {'id': officeIdOrDocId, 'name': label}
  Future<List<Map<String, String>>> listOffices() async {
    final snap = await _col.orderBy('name').get();

    return snap.docs.map((d) {
      final m = d.data();
      final value = (m['officeId'] ?? d.id).toString();
      final label = (m['name'] ?? value).toString();

      return {'id': value, 'name': label};
    }).toList();
  }

  /// Optional helper: fetch a single office's name by business officeId.
  Future<String?> getOfficeNameByOfficeId(String officeIdValue) async {
    final snap = await _col
        .where('officeId', isEqualTo: officeIdValue)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;

    final m = snap.docs.first.data();
    return (m['name'] ?? officeIdValue).toString();
  }
}
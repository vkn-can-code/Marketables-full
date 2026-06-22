// lib/services/createuser_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';

class UserRepository {
  final _db = FirebaseFirestore.instance;

  // strongly-typed collections
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _positions =>
      _db.collection('positions');

  // --------------------------
  // Users
  // --------------------------

  Future<List<AppUser>> listUsers({
    required String requesterRole,
    required String requesterOfficeId,
    String? officeFilterForSuperAdmin,
  }) async {
    Query<Map<String, dynamic>> q = _users.orderBy('name');

    if (requesterRole != 'superadmin') {
      q = q.where('officeId', isEqualTo: requesterOfficeId);
    } else if (officeFilterForSuperAdmin != null &&
        officeFilterForSuperAdmin.isNotEmpty) {
      q = q.where('officeId', isEqualTo: officeFilterForSuperAdmin);
    }

    final snap = await q.get();
    return snap.docs.map((d) => AppUser.fromDoc(d)).toList();
  }

  /// Create a user. Optionally pass a `positionId` from the positions table.
  /// Always writes a normalized `positionLower` for robust querying.
  Future<AppUser> createUser(AppUser user, {String? positionId}) async {
    final data = user.toMap();

    // ensure positionLower exists
    data['positionLower'] = (user.position ?? '').trim().toLowerCase();

    // IMPORTANT: ensure officeId is the business id (not doc id)
    // If your UI supplies selectedOfficeId (business id) on AppUser.office or AppUser.officeId,
    // persist as `officeId` so other queries can filter by it.
    if ((data['officeId'] ?? '').toString().isEmpty) {
      // fallback: try `office` field if UI stored a name; not ideal but preserves previous behaviour
      final fallback = (data['office'] ?? '').toString();
      if (fallback.isNotEmpty) data['officeId'] = fallback;
    }

    if (positionId != null && positionId.isNotEmpty) {
      data['positionId'] = positionId;
    }

    final docRef = await _users.add(data);
    final created = await docRef.get();
    return AppUser.fromDoc(created);
  }

  /// Update a user. Keeps `positionLower` in sync; preserves/updates optional `positionId`.
  Future<void> updateUser(AppUser user, {String? positionId}) async {
    final data = user.toMap();
    data['positionLower'] = (user.position ?? '').trim().toLowerCase();

    // ensure officeId remains present if UI provided office selection
    if ((data['officeId'] ?? '').toString().isEmpty) {
      final fallback = (data['office'] ?? '').toString();
      if (fallback.isNotEmpty) data['officeId'] = fallback;
    }

    if (positionId != null && positionId.isNotEmpty) {
      data['positionId'] = positionId;
    }

    // use merge to avoid accidentally wiping fields
    await _users.doc(user.id).set(data, SetOptions(merge: true));
  }

  Future<void> deleteUser(String id) async {
    await _users.doc(id).delete();
  }

  /// Derive offices from the dedicated `offices` collection (preferred).
  /// Returns list of maps { id: officeIdOrDocId, name: label }.
  Future<List<Map<String, String>>> listOffices() async {
    final officesCol = _db.collection('offices');
    final snap = await officesCol.orderBy('name').get();

    // prefer the business officeId field, fallback to doc id
    final list = snap.docs.map((d) {
      final m = d.data() as Map<String, dynamic>;
      final value = (m['officeId'] ?? d.id).toString();
      final label = (m['name'] ?? value).toString();
      return {'id': value, 'name': label};
    }).toList();

    // if the offices collection is empty, fall back to deriving from users (legacy)
    if (list.isEmpty) {
      final userSnap = await _users.get();
      final set = <String, String>{};
      for (final d in userSnap.docs) {
        final data = d.data() as Map<String, dynamic>;
        final officeId = (data['officeId'] ?? '').toString();
        final officeName = (data['office'] ?? '').toString();
        if (officeId.isNotEmpty) set[officeId] = officeName;
      }
      return set.entries.map((e) => {'id': e.key, 'name': e.value}).toList();
    }

    return list;
  }

  // --------------------------
  // Positions (roles) helpers
  // --------------------------

  /// Returns list of positions `{ id, name }`
  Future<List<Map<String, String>>> listPositions() async {
    final snap = await _positions.orderBy('name').get();
    return snap.docs.map((d) {
      final m = d.data();
      return {
        'id': d.id,
        'name': (m['name'] ?? '').toString(),
      };
    }).toList();
  }

  /// Create a new position and return its doc id
  Future<String> createPosition(String name) async {
    final doc = await _positions.add({
      'name': name,
      'nameLower': name.trim().toLowerCase(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  // --------------------------
  // (Optional) one-time backfill utility
  // --------------------------

  /// Call once to ensure all existing users have `positionLower` populated.
  Future<void> backfillPositionLower() async {
    final snap = await _users.get();
    for (final d in snap.docs) {
      final m = d.data();
      final pos = (m['position'] ?? '').toString();
      final lower = pos.trim().toLowerCase();
      if ((m['positionLower'] ?? '') != lower) {
        await d.reference.update({'positionLower': lower});
      }
    }
  }

  /// Notify all admins of the specified office and all superadmins about a signup request.
  /// Creates simple docs in 'approvals' collection that admin UI can query.
  Future<void> notifyAdminsForSignup({
    required String signupUserId,
    required String signupUserName,
    required String officeId,
    required String officeName,
  }) async {
    final approvals = _db.collection('approvals');

    // find admins for that office
    final adminSnap = await _users
        .where('officeId', isEqualTo: officeId)
        .where('role', isEqualTo: 'admin')
        .get();

    // find superadmins
    final superSnap = await _users.where('role', isEqualTo: 'superadmin').get();

    // combine recipients (avoid duplicates)
    final recipients = <String>{};

    for (final d in adminSnap.docs) {
      recipients.add(d.id);
    }
    for (final d in superSnap.docs) {
      recipients.add(d.id);
    }

    final batch = _db.batch();
    final now = FieldValue.serverTimestamp();

    for (final recipientId in recipients) {
      final docRef = approvals.doc(); // auto id
      batch.set(docRef, {
        'type': 'signup_request',
        'recipientId': recipientId,
        'signupUserId': signupUserId,
        'signupUserName': signupUserName,
        'officeId': officeId,
        'officeName': officeName,
        'createdAt': now,
        'read': false,
      });
    }

    await batch.commit();
  }
  Future<void> deletePosition(String id) async {
    await _positions.doc(id).delete();
  }
}

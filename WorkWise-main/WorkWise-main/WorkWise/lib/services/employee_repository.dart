// lib/services/employee_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Employee {
  final String uid;
  final String name;
  final String email;
  final String position;       // human-readable
  final String? positionId;    // optional
  final String? officeId;

  Employee({
    required this.uid,
    required this.name,
    required this.email,
    required this.position,
    this.positionId,
    this.officeId,
  });

  factory Employee.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>? ?? {};
    return Employee(
      uid: d.id,
      name: (m['name'] ?? '').toString(),
      email: (m['email'] ?? '').toString(),
      position: (m['position'] ?? '').toString(),
      positionId: (m['positionId'] ?? '').toString().isEmpty ? null : (m['positionId'] ?? '').toString(),
      officeId: (m['officeId'] ?? '').toString().isEmpty ? null : (m['officeId'] ?? '').toString(),
    );
  }
}

class EmployeeRepository {
  final _db = FirebaseFirestore.instance;

  /// Fetch employees by position. Robust to:
  /// - case differences (uses `positionLower`)
  /// - old docs without `positionLower`
  /// - docs that stored an id in `positionId`
  Future<List<Employee>> fetchEmployees({
    required String position,
    String? officeId,
    bool superAdmin = false,   // <--- NEW
  }) async {
    final lower = position.trim().toLowerCase();
    final col = _db.collection('users');

    Query q = col;

    // SUPERADMIN → ignore officeId
    if (!superAdmin && officeId != null && officeId.isNotEmpty) {
      q = q.where('officeId', isEqualTo: officeId);
    }

    // 1) Primary: normalized field
    final s1 = await q.where('positionLower', isEqualTo: lower).get();
    if (s1.docs.isNotEmpty) {
      return s1.docs.map((d) => Employee.fromDoc(d)).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
    }

    // 2) Fallback: legacy position
    final s2 = await q.where('position', isEqualTo: position).get();
    if (s2.docs.isNotEmpty) {
      return s2.docs.map((d) => Employee.fromDoc(d)).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
    }

    // 3) Fallback: in-memory case-insensitive
    final s3 = await q.get();
    final list = s3.docs
        .where((d) => ((d.data() as Map<String, dynamic>)['position'] ?? '')
        .toString()
        .toLowerCase() == lower)
        .map((d) => Employee.fromDoc(d))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    return list;
  }

}

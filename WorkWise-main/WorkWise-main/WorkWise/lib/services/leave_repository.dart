// lib/services/leave_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/leave_request.dart';

class LeaveRepository {
  final _fs = FirebaseFirestore.instance;
  CollectionReference get _col => _fs.collection('leaves');

  // Create a new leave request
  Future<void> create(LeaveRequest req) async {
    await _col.add(req.toMap());
  }

  // Stream leaves for the admin view (office + status filters)
  Stream<List<LeaveRequest>> streamOffice({
    required String role,
    required String officeId,
    String? officeFilterForSA,
    String? statusFilter,
  }) {
    Query q = _col.orderBy('createdAt', descending: true);

    if (role != 'superadmin') {
      q = q.where('officeId', isEqualTo: officeId);
    } else if (officeFilterForSA != null && officeFilterForSA.isNotEmpty) {
      q = q.where('officeId', isEqualTo: officeFilterForSA);
    }

    if (statusFilter != null) {
      q = q.where('leaveStatus', isEqualTo: statusFilter);
    }

    return q.snapshots().map(
      (s) => s.docs.map((d) => LeaveRequest.fromDoc(d)).toList(),
    );
  }

  // Simple helpers (kept for backwards-compat)
  Future<void> approve(String id, {required bool paid}) async {
    await _col.doc(id).update({'leaveStatus': 'Approved', 'paid': paid});
  }

  Future<void> reject(String id) async {
    await _col.doc(id).update({'leaveStatus': 'Rejected', 'paid': null});
  }

  // ✅ FIX: this should record whether a certificate was PROVIDED,
  // not flip the 'certificateRequired' flag.
  Future<void> setCertificateProvided(String id, bool provided) async {
    await _col.doc(id).update({'certificateProvided': provided});
  }

  /// ✅ NEW: Unified helper your ApproveLeaveScreen expects.
  /// Use this to approve/reject and optionally attach `paid` and `certificateProvided`.
  Future<void> updateLeaveDecision({
    required String id,
    required String decision, // 'Approved' | 'Rejected'
    bool? paid,               // true/false for approved; null when rejected
    bool? certificateProvided,
  }) async {
    final data = <String, dynamic>{
      'leaveStatus': decision,
    };
    if (paid != null) data['paid'] = paid;
    if (certificateProvided != null) {
      data['certificateProvided'] = certificateProvided;
    }
    await _col.doc(id).update(data);
  }

  /// Stream a user's leaves (optionally by month and status)
  Stream<List<LeaveRequest>> streamUserLeaves({
    required String userId,
    DateTime? month,
    String? statusFilter, // 'Pending' | 'Approved' | 'Rejected'
  }) {
    Query q = _col.where('userId', isEqualTo: userId);

    if (month != null) {
      final start = DateTime(month.year, month.month, 1);
      final next = DateTime(month.year, month.month + 1, 1);
      q = q
          .where('fromDate', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('fromDate', isLessThan: Timestamp.fromDate(next))
          .orderBy('fromDate', descending: true);
    } else {
      q = q.orderBy('createdAt', descending: true);
    }

    if (statusFilter != null && statusFilter.isNotEmpty) {
      q = q.where('leaveStatus', isEqualTo: statusFilter);
    }

    return q.snapshots().map(
      (s) => s.docs.map((d) => LeaveRequest.fromDoc(d)).toList(),
    );
  }
}

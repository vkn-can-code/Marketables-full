//leave_stats_repostiory
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// ===========================================================================
/// MODEL
/// ===========================================================================

class LeaveStats {
  final String month;

  final double clPaid;
  final double clUnpaid;

  final double mlPaid;
  final double mlUnpaid;

  /// Late leaves are ALWAYS unpaid
  final double lateLeaves;

  LeaveStats({
    required this.month,
    required this.clPaid,
    required this.clUnpaid,
    required this.mlPaid,
    required this.mlUnpaid,
    required this.lateLeaves,
  });

  /// ================= UI COMPATIBILITY GETTERS =================

  double get clUsed => clPaid + clUnpaid;
  double get mlUsed => mlPaid + mlUnpaid;

  /// (can be extended later if you introduce limits)
  double get mlRemain => 0.0;

  /// Late leaves are unpaid by rule
  double get unpaid => clUnpaid + mlUnpaid + lateLeaves;

  double get halfDayFromLate => lateLeaves;

  double get totalUnpaid => clUnpaid + mlUnpaid + lateLeaves;

  factory LeaveStats.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>? ?? {};
    double _d(x) => (x is num) ? x.toDouble() : 0.0;

    return LeaveStats(
      month: m['month'] ?? '',
      clPaid: _d(m['clPaid']),
      clUnpaid: _d(m['clUnpaid']),
      mlPaid: _d(m['mlPaid']),
      mlUnpaid: _d(m['mlUnpaid']),
      lateLeaves: _d(m['lateLeaves']),
    );
  }
}

/// ===========================================================================
/// REPOSITORY
/// ===========================================================================

class LeaveStatsRepository {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  // ---------------------------------------------------------------------------
  // STREAM
  // ---------------------------------------------------------------------------

  Stream<LeaveStats?> streamMonth(String uid, String yyyyMM) {
    return _monthRef(uid, yyyyMM)
        .snapshots()
        .map((s) => s.exists ? LeaveStats.fromDoc(s) : null);
  }

  // ---------------------------------------------------------------------------
  // INIT
  // ---------------------------------------------------------------------------

  Future<void> ensureMonthExists(String uid, String yyyyMM) async {
    final ref = _monthRef(uid, yyyyMM);
    if ((await ref.get()).exists) return;

    await ref.set({
      'month': yyyyMM,
      'clPaid': 0.0,
      'clUnpaid': 0.0,
      'mlPaid': 0.0,
      'mlUnpaid': 0.0,
      'lateLeaves': 0.0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------------------------------------------------------------------
  // ATTENDANCE → LATE LEAVE (ALWAYS UNPAID)
  // ---------------------------------------------------------------------------

  Future<void> applyHalfDayFromAttendance({
    required String userId,
    required DateTime date,
    double amount = 0.5,
  }) async {
    await applyLateLeave(uid: userId, date: date, amount: amount);
  }

  Future<void> applyLateLeave({
    required String uid,
    required DateTime date,
    double amount = 0.5,
  }) async {
    final key = _yyyyMM(DateTime(date.year, date.month, 1));
    await ensureMonthExists(uid, key);

    final ref = _monthRef(uid, key);

    await _fs.runTransaction((tx) async {
      final m = (await tx.get(ref)).data()!;
      double _d(x) => (x is num) ? x.toDouble() : 0.0;

      double late = _d(m['lateLeaves']);

      /// ✅ Late leave is ALWAYS unpaid
      /// ❌ Does NOT affect clPaid or clUnpaid
      late += amount;

      tx.update(ref, {
        'lateLeaves': late,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // ---------------------------------------------------------------------------
  // CASUAL LEAVE (APPROVED)
  // ---------------------------------------------------------------------------

  Future<void> applyApprovedCasualLeave({
    required String uid,
    required DateTime fromDate,
    required DateTime toDate,
    required bool paid,
    double? amountDays,
  }) async {
    final key = _yyyyMM(DateTime(fromDate.year, fromDate.month, 1));
    await ensureMonthExists(uid, key);

    final days =
        amountDays ?? (toDate.difference(fromDate).inDays + 1).toDouble();

    final ref = _monthRef(uid, key);

    await _fs.runTransaction((tx) async {
      final m = (await tx.get(ref)).data()!;
      double _d(x) => (x is num) ? x.toDouble() : 0.0;

      double clPaid = _d(m['clPaid']);
      double clUnpaid = _d(m['clUnpaid']);

      if (paid) {
        clPaid += days;
      } else {
        clUnpaid += days;
      }

      tx.update(ref, {
        'clPaid': clPaid,
        'clUnpaid': clUnpaid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // ---------------------------------------------------------------------------
  // MEDICAL LEAVE (APPROVED)
  // ---------------------------------------------------------------------------

  Future<void> applyApprovedSickLeave({
    required String uid,
    required DateTime fromDate,
    required DateTime toDate,
    required bool paid,
    double? amountDays,
  }) async {
    final key = _yyyyMM(DateTime(fromDate.year, fromDate.month, 1));
    await ensureMonthExists(uid, key);

    final days =
        amountDays ?? (toDate.difference(fromDate).inDays + 1).toDouble();

    final ref = _monthRef(uid, key);

    await _fs.runTransaction((tx) async {
      final m = (await tx.get(ref)).data()!;
      double _d(x) => (x is num) ? x.toDouble() : 0.0;

      double mlPaid = _d(m['mlPaid']);
      double mlUnpaid = _d(m['mlUnpaid']);

      if (paid) {
        mlPaid += days;
      } else {
        mlUnpaid += days;
      }

      tx.update(ref, {
        'mlPaid': mlPaid,
        'mlUnpaid': mlUnpaid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Alias used by UI / old code (DO NOT REMOVE)
  Future<void> applyApprovedMedicalLeave({
    required String uid,
    required DateTime fromDate,
    required DateTime toDate,
    required bool paid,
    double? amountDays,
  }) {
    return applyApprovedSickLeave(
      uid: uid,
      fromDate: fromDate,
      toDate: toDate,
      paid: paid,
      amountDays: amountDays,
    );
  }

  // ---------------------------------------------------------------------------
  // STAFF SCREEN ASYNC HELPERS (SAFE DEFAULTS)
  // ---------------------------------------------------------------------------

  Future<double> computeLateLeaves(String uid, DateTime month) async {
    return 0.0;
  }

  Future<double> getMlCarryIn(String uid, DateTime month) async {
    return 0.0;
  }

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------

  DocumentReference<Map<String, dynamic>> _monthRef(
      String uid, String yyyyMM) {
    return _fs.collection('stats').doc(uid).collection('months').doc(yyyyMM);
  }

  String _yyyyMM(DateTime dt) => DateFormat('yyyy-MM').format(dt);
}
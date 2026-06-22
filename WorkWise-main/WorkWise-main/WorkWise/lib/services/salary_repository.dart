import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// =======================
/// Salary Profile (current settings)
/// =======================
class SalaryProfile {
  final String userId;
  final double baseSalary;     // derived monthly base (workingDays × basePerDay)
  final String currency;
  final double basePerDay;
  final int workingDays;

  SalaryProfile({
    required this.userId,
    required this.baseSalary,
    required this.currency,
    required this.basePerDay,
    required this.workingDays,
  });

  factory SalaryProfile.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>? ?? {};
    double _d(x) => (x is num) ? x.toDouble() : double.tryParse('$x') ?? 0.0;

    final perDay = _d(m['basePerDay']);
    final days = (m['workingDays'] ?? 26) as int;

    return SalaryProfile(
      userId: d.id,
      basePerDay: perDay,
      workingDays: days,
      baseSalary: _d(m['baseSalary'] == 0 ? perDay * days : m['baseSalary']),
      currency: (m['currency'] ?? 'INR').toString(),
    );
  }
}

/// =======================
/// Payroll Month Snapshot
/// =======================
class PayrollMonth {
  final String monthKey; // yyyy-MM
  final double baseSalarySnapshot;
  final double bonus;
  final double approvedUnpaid;
  final double manualUnpaid;
  final double totalUnpaid;
  final double gross;
  final double netSalary;

  PayrollMonth({
    required this.monthKey,
    required this.baseSalarySnapshot,
    required this.bonus,
    required this.approvedUnpaid,
    required this.manualUnpaid,
    required this.totalUnpaid,
    required this.gross,
    required this.netSalary,
  });

  factory PayrollMonth.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>? ?? {};
    double _d(x) => (x is num) ? x.toDouble() : double.tryParse('$x') ?? 0.0;

    final approved = _d(m['approvedUnpaid']);
    final manual = _d(m['manualUnpaid']);
    final total = approved + manual;

    return PayrollMonth(
      monthKey: (m['month'] ?? d.id).toString(),
      baseSalarySnapshot: _d(m['baseSalarySnapshot']),
      bonus: _d(m['bonus']),
      approvedUnpaid: approved,
      manualUnpaid: manual,
      totalUnpaid: total,
      gross: _d(m['gross']),
      netSalary: _d(m['netSalary']),
    );
  }

  static PayrollMonth empty(String monthKey, {double base = 0}) {
    return PayrollMonth(
      monthKey: monthKey,
      baseSalarySnapshot: base,
      bonus: 0,
      approvedUnpaid: 0,
      manualUnpaid: 0,
      totalUnpaid: 0,
      gross: base,
      netSalary: base,
    );
  }
}

/// =======================
/// Salary Repository
/// =======================
class SalaryRepository {
  final _fs = FirebaseFirestore.instance;

  static String monthKey(DateTime dt) => DateFormat('yyyy-MM').format(dt);

  // ---------- Users / Offices ----------

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamUsersByOffice({String? officeId}) {
    Query<Map<String, dynamic>> q = _fs.collection('users').orderBy('name');
    if (officeId != null && officeId.isNotEmpty) {
      q = q.where('officeId', isEqualTo: officeId);
    }
    return q.snapshots().map((s) => s.docs);
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamOffices() {
    return _fs.collection('offices').orderBy('name').snapshots().map((s) => s.docs);
  }

  // ---------- Salary Profile ----------

  Future<SalaryProfile> getOrCreateProfile(String userId) async {
    final ref = _fs.collection('salaries').doc(userId);
    final snap = await ref.get();

    if (!snap.exists) {
      const perDay = 0.0;
      const days = 26;

      await ref.set({
        'basePerDay': perDay,
        'workingDays': days,
        'baseSalary': perDay * days,
        'currency': 'INR',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return SalaryProfile(
        userId: userId,
        basePerDay: perDay,
        workingDays: days,
        baseSalary: 0,
        currency: 'INR',
      );
    }

    return SalaryProfile.fromDoc(snap);
  }

  Future<void> updateSalaryProfile({
    required String userId,
    required double basePerDay,
    required int workingDays,
    String currency = 'INR',
  }) {
    final baseSalary = basePerDay * workingDays;
    return _fs.collection('salaries').doc(userId).set({
      'basePerDay': basePerDay,
      'workingDays': workingDays,
      'baseSalary': baseSalary,
      'currency': currency,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ---------- Leaves ----------

  Future<int> countApprovedUnpaidForMonth(String userId, DateTime month) async {
    final start = DateTime(month.year, month.month, 1);
    final next = DateTime(month.year, month.month + 1, 1);

    final q = await _fs
        .collection('leaves')
        .where('userId', isEqualTo: userId)
        .where('leaveStatus', isEqualTo: 'Approved')
        .where('paid', isEqualTo: false)
        .where('fromDate', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('fromDate', isLessThan: Timestamp.fromDate(next))
        .orderBy('fromDate')
        .get();

    return q.docs.length;
  }

  // ---------- Payroll Ledger ----------

  DocumentReference<Map<String, dynamic>> _payrollDoc(String userId, String month) {
    return _fs.collection('payroll').doc(userId).collection('months').doc(month);
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamPayrollMonths(String userId) {
    return _fs
        .collection('payroll')
        .doc(userId)
        .collection('months')
        .orderBy('month', descending: true)
        .snapshots()
        .map((s) => s.docs);
  }

  Future<PayrollMonth> getPayrollMonth(String userId, DateTime month, {double? baseFallback}) async {
    final key = monthKey(month);
    final snap = await _payrollDoc(userId, key).get();
    if (!snap.exists) return PayrollMonth.empty(key, base: baseFallback ?? 0);
    return PayrollMonth.fromDoc(snap);
  }

  /// Core payroll save (per-day deduction model)
  Future<void> savePayrollMonth({
    required String userId,
    required DateTime month,
    required double basePerDay,
    required int workingDays,
    required double bonus,
    required int manualUnpaid,
  }) async {
    final key = monthKey(month);

    final approvedUnpaid = await countApprovedUnpaidForMonth(userId, month);
    final totalUnpaid = approvedUnpaid + manualUnpaid;

    final baseSalary = basePerDay * workingDays;
    final deduction = basePerDay * totalUnpaid;
    final gross = baseSalary + bonus;
    final net = (gross - deduction).clamp(0, double.infinity);

    await _payrollDoc(userId, key).set({
      'month': key,
      'baseSalarySnapshot': baseSalary,
      'bonus': bonus,
      'approvedUnpaid': approvedUnpaid.toDouble(),
      'manualUnpaid': manualUnpaid.toDouble(),
      'totalUnpaid': totalUnpaid.toDouble(),
      'gross': gross,
      'netSalary': net,
      'computedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

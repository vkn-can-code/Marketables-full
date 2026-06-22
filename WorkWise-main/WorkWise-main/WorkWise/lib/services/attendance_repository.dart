import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attendance_day.dart';

class AttendanceRepository {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  String _dayId(String userId, DateTime dt) {
    final key = "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";
    return "${userId}_$key";
  }

  Timestamp _midnight(DateTime dt) {
    return Timestamp.fromDate(DateTime(dt.year, dt.month, dt.day));
  }

  DocumentReference<Map<String, dynamic>> _dayRef(String userId, DateTime dt) {
    return _fs.collection('attendance').doc(_dayId(userId, dt));
  }


  Stream<List<AttendanceDay>> streamRecentDays(String userId, {int limit = 30}) {
    final q = _fs
        .collection('attendance')
        .where('userId', isEqualTo: userId)
        .orderBy('date', descending: true)
        .limit(limit);

    return q.snapshots().map(
            (snap) => snap.docs.map((d) => AttendanceDay.fromDoc(d)).toList());
  }


  Future<List<AttendanceDay>> fetchDaysInMonth(String userId, DateTime month) async {
    final start = DateTime(month.year, month.month, 1);
    final nextMonth = DateTime(month.year, month.month + 1, 1);

    final q = await _fs
        .collection('attendance')
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThan: Timestamp.fromDate(nextMonth))
        .get();

    return q.docs.map((d) => AttendanceDay.fromDoc(d)).toList();
  }


  Future<void> clockIn({
    required String staffUserId,
    required String officeId,
    required String createdBy,
  }) async {
    final now = DateTime.now();
    final ref = _dayRef(staffUserId, now);
    final midnight = _midnight(now);

    await _fs.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        tx.set(ref, {
          'userId': staffUserId,
          'officeId': officeId,
          'createdBy': createdBy,
          'date': midnight,
          'checkIn': Timestamp.fromDate(now),
          'checkOut': null,
          'totalSeconds': 0,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        final m = snap.data()!;
        if (m['checkIn'] == null) {
          tx.update(ref, {'checkIn': Timestamp.fromDate(now)});
        }
      }
    });
  }

  /// Clock out
  Future<void> clockOut({required String staffUserId}) async {
    final now = DateTime.now();
    final ref = _dayRef(staffUserId, now);

    await _fs.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;

      final m = snap.data()!;
      if (m['checkIn'] == null) return;

      final checkIn = (m['checkIn'] as Timestamp).toDate();
      final secs = now.difference(checkIn).inSeconds;
      tx.update(ref, {
        'checkOut': Timestamp.fromDate(now),
        'totalSeconds': secs,
      });
    });
  }

  Future<bool> hasOpenSession(String userId) async {
    final ref = _dayRef(userId, DateTime.now());
    final snap = await ref.get();
    if (!snap.exists) return false;
    final m = snap.data()!;
    return m['checkIn'] != null && m['checkOut'] == null;
  }
}

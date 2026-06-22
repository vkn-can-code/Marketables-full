// lib/state/attendance_notifier.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // for Timestamp

import '../models/attendance_day.dart';
import '../services/attendance_repository.dart';


class AttendanceNotifier extends ChangeNotifier {
  final AttendanceRepository _repo;
  AttendanceNotifier(this._repo);

  List<AttendanceDay> recent = [];
  bool loading = false;

  Duration todayWorked = Duration.zero;
  Duration monthWorked = Duration.zero;

  Timer? _ticker;
  StreamSubscription<List<AttendanceDay>>? _sub;

  void start(String userId) {
    _sub?.cancel();
    loading = true;
    notifyListeners();

    _sub = _repo.streamRecentDays(userId).listen((days) {
      recent = days;
      _recompute(userId);
    }, onError: (_) {
      loading = false;
      notifyListeners();
    });
  }

  /// Cleanly stop listening & reset state (use on logout).
  /// Made async so callers can `await` full cleanup (especially stream cancellation).
  Future<void> stop() async {
    // cancel timer (sync)
    _ticker?.cancel();
    _ticker = null;

    // cancel subscription (async)
    try {
      await _sub?.cancel();
    } catch (_) {
      // ignore errors during cancellation
    }
    _sub = null;

    // reset state
    recent = [];
    todayWorked = Duration.zero;
    monthWorked = Duration.zero;
    loading = false;

    notifyListeners();
  }

  Future<void> _recompute(String userId) async {
    _computeToday();
    await _computeMonth(userId);
    loading = false;
    notifyListeners();

    // live tick if checked in
    _ticker?.cancel();
    final today = _todayRecord();
    if (today.checkIn != null && today.checkOut == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        _computeToday();
        notifyListeners();
      });
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  AttendanceDay _todayRecord() {
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);

    return recent.firstWhere(
      (d) => _isSameDay(d.date.toDate(), todayMidnight),
      orElse: () => AttendanceDay(
        id: '',
        userId: '',
        officeId: '',
        date: Timestamp.fromDate(todayMidnight),
        checkIn: null,
        checkOut: null,
        totalSeconds: 0,
      ),
    );
  }

  void _computeToday() {
    final d = _todayRecord();
    var secs = d.totalSeconds;
    if (d.checkIn != null && d.checkOut == null) {
      secs += DateTime.now().difference(d.checkIn!.toDate()).inSeconds;
    }
    todayWorked = Duration(seconds: secs);
  }

  Future<void> _computeMonth(String userId) async {
    final now = DateTime.now();
    final days = await _repo.fetchDaysInMonth(userId, now);
    final total = days.fold<int>(0, (sum, d) => sum + d.totalSeconds);
    monthWorked = Duration(seconds: total);
  }

  Future<void> clockIn({
    required String staffUserId,
    required String officeId,
    required String createdBy,
  }) async {
    loading = true;
    notifyListeners();
    await _repo.clockIn(
      staffUserId: staffUserId,
      officeId: officeId,
      createdBy: createdBy,
    );
    await _recompute(staffUserId);
  }

  Future<void> clockOut({required String staffUserId}) async {
    loading = true;
    notifyListeners();

    await _repo.clockOut(staffUserId: staffUserId); // ✅ FIXED

    await _recompute(staffUserId);
  }

  Future<bool> hasOpenSession(String staffUserId) =>
      _repo.hasOpenSession(staffUserId);

  @override
  void dispose() {
    // call stop() (async) without awaiting — dispose cannot be async.
    stop();
    super.dispose();
  }
}

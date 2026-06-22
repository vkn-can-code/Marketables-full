//leave_stats_notifier

import 'dart:async';
import 'package:flutter/material.dart';

import '../services/leave_stats_repository.dart';

class LeaveStatsNotifier extends ChangeNotifier {
  final LeaveStatsRepository _repo;

  LeaveStats? stats;
  StreamSubscription<LeaveStats?>? _sub;

  LeaveStatsNotifier(this._repo);

  void start(String uid, String yyyyMM) {
    _sub?.cancel();
    _sub = _repo.streamMonth(uid, yyyyMM).listen((s) {
      stats = s;
      notifyListeners();
    });
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}

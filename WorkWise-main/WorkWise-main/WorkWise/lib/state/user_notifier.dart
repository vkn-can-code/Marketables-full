// lib/state/user_notifier.dart
import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/user_repository.dart';

class UserNotifier extends ChangeNotifier {
  final UserRepository _repo;

  StreamSubscription<UserModel?>? _sub;

  UserModel? user;
  bool loading = false;

  String? _currentUid; // avoid duplicate subscriptions

  UserNotifier(this._repo);

  /// Start listening to a user's document.
  void startListening(String uid) {
    // If already listening to the same user, skip.
    if (_currentUid == uid && _sub != null) return;

    _sub?.cancel();
    _currentUid = uid;

    loading = true;
    notifyListeners();

    _sub = _repo.userStream(uid).listen((u) {
      user = u;
      loading = false;
      notifyListeners();
    }, onError: (e) {
      if (kDebugMode) {
        print('UserNotifier stream error: $e');
      }
      loading = false;
      notifyListeners();
    });
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    _currentUid = null;
    user = null;
    loading = false;
    notifyListeners();
  }

  /// Convenience getters
  String? get uid => user?.uid;
  String get role => (user?.role ?? '').toLowerCase();
  bool get isAdmin => role == 'admin';
  bool get isSuperAdmin => role == 'superadmin';

  @override
  void dispose() {
    // Ensure stream is cancelled when provider is disposed.
    _sub?.cancel();
    super.dispose();
  }
}

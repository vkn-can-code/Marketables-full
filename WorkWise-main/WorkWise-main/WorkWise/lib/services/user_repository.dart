import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class UserRepository {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  Stream<UserModel?> userStream(String uid) {
    return _fs.collection('users').doc(uid).snapshots().map((snap) {
      if (!snap.exists) return null;
      final data = snap.data()!;
      return UserModel.fromMap(snap.id, data);
    });
  }

  Future<UserModel?> fetchUserOnce(String uid) async {
    final snap = await _fs.collection('users').doc(uid).get();
    if (!snap.exists) return null;
    return UserModel.fromMap(snap.id, snap.data()!);
  }
}

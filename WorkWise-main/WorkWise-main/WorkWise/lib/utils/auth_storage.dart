// lib/utils/auth_storage.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthData {
  final String uid;
  final String role;
  final String? officeId;
  final String? displayName;

  AuthData({
    required this.uid,
    required this.role,
    this.officeId,
    this.displayName,
  });

  Map<String, String?> toMap() => {
        _kStorageUidKey: uid,
        _kStorageRoleKey: role,
        _kStorageOfficeKey: officeId,
        _kStorageNameKey: displayName,
      };

  @override
  String toString() => 'AuthData(uid: $uid, role: $role, officeId: $officeId, displayName: $displayName)';
}

// storage keys (shared)
const String _kStorageUidKey = 'workwise_uid';
const String _kStorageRoleKey = 'workwise_role';
const String _kStorageOfficeKey = 'workwise_office';
const String _kStorageNameKey = 'workwise_name';

class AuthStorage {
  static const _storage = FlutterSecureStorage();

  /// Store auth pieces (uid, role, optional officeId and displayName)
  static Future<void> storeAuth({
    required String uid,
    required String role,
    String? officeId,
    String? displayName,
  }) async {
    await _storage.write(key: _kStorageUidKey, value: uid);
    await _storage.write(key: _kStorageRoleKey, value: role);
    if (officeId != null) {
      await _storage.write(key: _kStorageOfficeKey, value: officeId);
    }
    if (displayName != null) {
      await _storage.write(key: _kStorageNameKey, value: displayName);
    }
  }

  /// Read stored auth. Returns null if no uid present.
  static Future<AuthData?> readAuth() async {
    final uid = await _storage.read(key: _kStorageUidKey);
    if (uid == null || uid.isEmpty) return null;
    final role = await _storage.read(key: _kStorageRoleKey) ?? '';
    final officeId = await _storage.read(key: _kStorageOfficeKey);
    final displayName = await _storage.read(key: _kStorageNameKey);
    return AuthData(uid: uid, role: role, officeId: officeId, displayName: displayName);
  }

  /// Convenience: read only uid
  static Future<String?> readUid() async => _storage.read(key: _kStorageUidKey);

  /// Clear all stored auth keys
  static Future<void> clear() async {
    try {
      await _storage.delete(key: _kStorageUidKey);
      await _storage.delete(key: _kStorageRoleKey);
      await _storage.delete(key: _kStorageOfficeKey);
      await _storage.delete(key: _kStorageNameKey);
    } catch (_) {
      // swallow errors; caller can log if desired
    }
  }
}

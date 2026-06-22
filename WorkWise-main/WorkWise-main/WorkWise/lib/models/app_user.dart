// lib/models/app_user.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String id;
  final String email;
  final String name;
  final String password;
  final String office;
  final String officeId;
  final String position;
  final String role;
  final String profilepic;
  final String mid; // now required
  final String status; // "full" | "part" | "probation"

  AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.password,
    required this.office,
    required this.officeId,
    required this.position,
    required this.role,
    required this.mid,
    required this.status,
    this.profilepic = '',
  });

  factory AppUser.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AppUser(
      id: doc.id,
      email: (d['email'] ?? '').toString(),
      name: (d['name'] ?? '').toString(),
      password: (d['password'] ?? '').toString(),
      office: (d['office'] ?? '').toString(),
      officeId: (d['officeId'] ?? '').toString(),
      position: (d['position'] ?? '').toString(),
      role: (d['role'] ?? 'staff').toString(),
      profilepic: (d['profilepic'] ?? '').toString(),
      mid: (d['mid'] ?? '').toString(),
      status: (d['status'] ?? 'full').toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'email': email,
    'name': name,
    'password': password,
    'office': office,
    'officeId': officeId,
    'position': position,
    'role': role,
    'profilepic': profilepic,
    'mid': mid,
    'status': status,
  };

  AppUser copyWith({
    String? id,
    String? email,
    String? name,
    String? password,
    String? office,
    String? officeId,
    String? position,
    String? role,
    String? profilepic,
    String? mid,
    String? status,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      password: password ?? this.password,
      office: office ?? this.office,
      officeId: officeId ?? this.officeId,
      position: position ?? this.position,
      role: role ?? this.role,
      profilepic: profilepic ?? this.profilepic,
      mid: mid ?? this.mid,
      status: status ?? this.status,
    );
  }
}

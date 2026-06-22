class UserModel {
  final String uid;
  final String email;
  final String name;
  final String role;
  final String? position;
  final String? profilePic;
  final String? officeId;
  final String? status;
  final String? mid;
  final String? office;

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.position,
    this.profilePic,
    this.officeId,
    this.status,
    this.mid,
    this.office,
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      email: (map['email'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      role: (map['role'] ?? '').toString(),
      position: (map['position'] ?? '').toString(),
      profilePic: (map['profilepic'] ?? '').toString(),
      officeId: (map['officeId'] ?? '').toString().isEmpty
          ? null
          : (map['officeId'] ?? '').toString(),
      status: (map['status'] ?? '').toString(),
      mid: (map['mid'] ?? '').toString().isEmpty ? null : (map['mid'] ?? '').toString(),
      office: (map['office'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'email': email,
    'name': name,
    'role': role,
    'position': position,
    'profilepic': profilePic,
    'officeId': officeId,
    'office' : office,
    'status': status,
    'mid': mid,
  };
}

import 'package:cloud_firestore/cloud_firestore.dart';

class OfficeModel {
  final String id;
  final String name;
  final String address;
  final String manager;
  final String managerMail;
  final String officeId; // business id like "office1"

  OfficeModel({
    required this.id,
    required this.name,
    required this.address,
    required this.manager,
    required this.managerMail,
    required this.officeId,
  });

  factory OfficeModel.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>? ?? {};
    return OfficeModel(
      id: d.id,
      name: (m['name'] ?? '').toString(),
      address: (m['address'] ?? '').toString(),
      manager: (m['manager'] ?? '').toString(),
      managerMail: (m['managerMail'] ?? '').toString(),
      officeId: (m['officeId'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'address': address,
    'manager': manager,
    'managerMail': managerMail,
    'officeId': officeId,
  };
}

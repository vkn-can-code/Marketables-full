import 'package:cloud_firestore/cloud_firestore.dart';

class LeaveRequest {
  final String id;
  final String userId;
  final String userName;
  final String officeId;
  final String category;          // Sick / Personal / Annual / etc. 
  final String description;       // reason 
  final String emergencyContact;
  final DateTime fromDate;
  final DateTime toDate;
  final double amountDays;        // e.g., 0.5, 1, 2 
  final String status;            // Pending | Approved | Rejected 
  final bool? paid;               // null until approved 
  final DateTime createdAt;

  final bool certificateRequired;

  LeaveRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.officeId,
    required this.category,
    required this.description,
    required this.emergencyContact,
    required this.fromDate,
    required this.toDate,
    required this.amountDays,
    required this.status,
    required this.paid,
    required this.createdAt,
    this.certificateRequired = false,
  });

  String get leaveStatus => status;
  String get leaveDescription => description;

  factory LeaveRequest.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>;
    return LeaveRequest(
      id: d.id,
      userId: m['userId'] ?? '',
      userName: m['userName'] ?? '',
      officeId: m['officeId'] ?? '',
      category: m['category'] ?? '',
      description: m['leaveDescription'] ?? '',
      emergencyContact: '${m['emergencyContact'] ?? ''}',
      fromDate: (m['fromDate'] as Timestamp).toDate(),
      toDate: (m['toDate'] as Timestamp).toDate(),
      amountDays: (m['amountDays'] ?? 1).toDouble(),
      status: m['leaveStatus'] ?? 'Pending',
      paid: m['paid'],
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.now(),
      certificateRequired: (m['certificateRequired'] ?? false) as bool,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'userName': userName,
    'officeId': officeId,
    'category': category,
    'leaveDescription': description,
    'emergencyContact': emergencyContact,
    'fromDate': Timestamp.fromDate(fromDate),
    'toDate': Timestamp.fromDate(toDate),
    'amountDays': amountDays,
    'leaveStatus': status,
    'paid': paid,
    'createdAt': Timestamp.fromDate(createdAt),
    'certificateRequired': certificateRequired,
  };
} 
// lib/models/task_notification.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class TaskNotification {
  final String id;
  final String type; // 'auto_task' | 'reminder' | ...
  final Map<String, dynamic> payload;
  final String officeId;
  final String status; // 'pending' | 'assigned' | 'dismissed'
  final String? assignedTaskId;
  final String? assignedBy;
  final Timestamp? createdAt;

  TaskNotification({
    required this.id,
    required this.type,
    required this.payload,
    required this.officeId,
    required this.status,
    this.assignedTaskId,
    this.assignedBy,
    this.createdAt,
  });

  factory TaskNotification.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>? ?? {};
    return TaskNotification(
      id: d.id,
      type: (m['type'] ?? '').toString(),
      payload: Map<String, dynamic>.from(m['payload'] ?? {}),
      officeId: (m['officeId'] ?? '').toString(),
      status: (m['status'] ?? 'pending').toString(),
      assignedTaskId: m['assignedTaskId'] as String?,
      assignedBy: m['assignedBy'] as String?,
      createdAt: m['createdAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toMap() => {
    'type': type,
    'payload': payload,
    'officeId': officeId,
    'status': status,
    'assignedTaskId': assignedTaskId,
    'assignedBy': assignedBy,
    'createdAt': createdAt ?? FieldValue.serverTimestamp(),
  };
}

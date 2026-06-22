// lib/models/task_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  final String id;
  final String title;
  final String description;
  final String assignedTo;
  final String assignedBy;
  final String officeId;
  final String role; // e.g., "Admission Counsellor"
  final Map<String, dynamic>? metrics;
  final String? feedback;
  final String priority;
  final String difficulty;
  final String status;
  final Timestamp? createdAt;
  final Timestamp? taskFrom;
  final Timestamp? taskTo;
  final String? approvedBy;
  final Timestamp? approvedAt;

  // New fields
  final List<Map<String, dynamic>>? reassignmentHistory;
  final String? subMentor;
  final int? bonusAllocated;

  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.assignedTo,
    required this.assignedBy,
    required this.officeId,
    required this.role,
    required this.metrics,
    required this.feedback,
    required this.priority,
    required this.difficulty,
    required this.status,
    required this.createdAt,
    this.taskFrom,
    this.taskTo,
    this.approvedBy,
    this.approvedAt,
    this.reassignmentHistory,
    this.subMentor,
    this.bonusAllocated,
  });

  factory TaskModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    // parse reassignment history defensively
    List<Map<String, dynamic>>? history;
    if (data['reassignmentHistory'] is List) {
      history = (data['reassignmentHistory'] as List)
          .where((e) => e is Map)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }

    int? bonus;
    final rawBonus = data['bonusAllocated'];
    if (rawBonus is int) bonus = rawBonus;
    else if (rawBonus is double) bonus = rawBonus.toInt();
    else if (rawBonus != null) {
      try {
        bonus = int.parse(rawBonus.toString());
      } catch (_) {
        bonus = 0;
      }
    }

    final feedbackRaw = data['feedback'];
    final feedback = (feedbackRaw == null || feedbackRaw.toString().trim().isEmpty) ? null : feedbackRaw.toString();

    return TaskModel(
      id: doc.id,
      title: (data['taskTitle'] ?? '').toString(),
      description: (data['taskDescription'] ?? '').toString(),
      assignedTo: (data['assignedTo'] ?? '').toString(),
      assignedBy: (data['assignedBy'] ?? '').toString(),
      officeId: (data['officeId'] ?? '').toString(),
      role: (data['role'] ?? '').toString(),
      metrics: (data['metrics'] as Map<String, dynamic>?)?.cast<String, dynamic>(),
      feedback: feedback,
      priority: (data['priority'] ?? '').toString(),
      difficulty: (data['difficulty'] ?? '').toString(),
      status: (data['status'] ?? 'todo').toString(),
      createdAt: data['createdAt'] as Timestamp?,
      taskFrom: data['taskFrom'] as Timestamp?,
      taskTo: data['taskTo'] as Timestamp?,
      approvedBy: (data['approvedBy'] ?? '')?.toString() == '' ? null : (data['approvedBy'] ?? '').toString(),
      approvedAt: data['approvedAt'] as Timestamp?,
      reassignmentHistory: history,
      subMentor: (data['subMentor'] ?? '')?.toString() == '' ? null : (data['subMentor'] ?? '').toString(),
      bonusAllocated: bonus ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'taskTitle': title,
    'taskDescription': description,
    'assignedTo': assignedTo,
    'assignedBy': assignedBy,
    'officeId': officeId,
    'role': role,
    'metrics': metrics,
    'feedback': feedback,
    'priority': priority,
    'difficulty': difficulty,
    'status': status,
    'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    'taskFrom': taskFrom,
    'taskTo': taskTo,
    'approvedBy': approvedBy,
    'approvedAt': approvedAt,
    'reassignmentHistory': reassignmentHistory,
    'subMentor': subMentor,
    'bonusAllocated': bonusAllocated ?? 0,
  };
}

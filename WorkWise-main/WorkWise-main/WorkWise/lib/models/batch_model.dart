// lib/models/batch_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class BatchModel {
  final String id;
  final String name;
  final String type; // "Beginner" / "Advanced" / "Offline" / combined label
  final String level; // e.g. "Beginner" / "Advanced" / ""
  final String officeId; // office doc id or office field value you use
  final DateTime startDate;
  final DateTime endDate;
  final int totalSessions;
  final List<BatchSession> sessions; // optional sub-docs stored in the batch doc

  BatchModel({
    required this.id,
    required this.name,
    required this.type,
    required this.level,
    required this.officeId,
    required this.startDate,
    required this.endDate,
    required this.totalSessions,
    required this.sessions,
  });

  factory BatchModel.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>? ?? {};
    DateTime _dt(x) {
      if (x == null) return DateTime.now();
      if (x is Timestamp) return x.toDate();
      if (x is DateTime) return x;
      return DateTime.tryParse(x.toString()) ?? DateTime.now();
    }

    final sess = (m['sessions'] as List<dynamic>?)
        ?.map((e) => BatchSession.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList() ??
        [];

    return BatchModel(
      id: d.id,
      name: (m['name'] ?? '').toString(),
      type: (m['type'] ?? '').toString(),
      level: (m['level'] ?? '').toString(),
      officeId: (m['officeId'] ?? '').toString(),
      startDate: _dt(m['startDate']),
      endDate: _dt(m['endDate']),
      totalSessions: (m['totalSessions'] ?? 0) is int ? m['totalSessions'] : int.tryParse('${m['totalSessions']}') ?? 0,
      sessions: sess,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'type': type,
    'level': level,
    'officeId': officeId,
    'startDate': Timestamp.fromDate(startDate),
    'endDate': Timestamp.fromDate(endDate),
    'totalSessions': totalSessions,
    'sessions': sessions.map((s) => s.toMap()).toList(),
  };
}

class BatchSession {
  final String id; // local id (uuid or index)
  final int sessionNumber;
  final String topic;
  final DateTime date;
  final String time; // store as string "10:30 AM" or ISO time portion

  BatchSession({
    required this.id,
    required this.sessionNumber,
    required this.topic,
    required this.date,
    required this.time,
  });

  factory BatchSession.fromMap(Map<String, dynamic> m) {
    DateTime _dt(x) {
      if (x == null) return DateTime.now();
      if (x is Timestamp) return x.toDate();
      if (x is DateTime) return x;
      return DateTime.tryParse(x.toString()) ?? DateTime.now();
    }

    return BatchSession(
      id: (m['id'] ?? '').toString(),
      sessionNumber: (m['sessionNumber'] ?? 0) is int ? m['sessionNumber'] : int.tryParse('${m['sessionNumber']}') ?? 0,
      topic: (m['topic'] ?? '').toString(),
      date: _dt(m['date']),
      time: (m['time'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'sessionNumber': sessionNumber,
    'topic': topic,
    'date': Timestamp.fromDate(date),
    'time': time,
  };
}

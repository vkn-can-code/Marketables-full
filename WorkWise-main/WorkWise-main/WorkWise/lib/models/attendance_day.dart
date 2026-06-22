import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceDay {
  final String id; // doc id
  final String userId;
  final String officeId;
  final Timestamp date; // midnight timestamp
  final Timestamp? checkIn;
  final Timestamp? checkOut;
  final int totalSeconds;

  AttendanceDay({
    required this.id,
    required this.userId,
    required this.officeId,
    required this.date,
    required this.checkIn,
    required this.checkOut,
    required this.totalSeconds,
  });

  factory AttendanceDay.fromDoc(DocumentSnapshot doc) {
    final m = (doc.data() as Map<String, dynamic>? ?? {});
    return AttendanceDay(
      id: doc.id,
      userId: (m['userId'] ?? '').toString(),
      officeId: (m['officeId'] ?? '').toString(),
      date: m['date'] as Timestamp? ?? Timestamp.now(),
      checkIn: m['checkIn'] as Timestamp?,
      checkOut: m['checkOut'] as Timestamp?,
      totalSeconds: (m['totalSeconds'] ?? 0) is int
          ? m['totalSeconds']
          : int.tryParse((m['totalSeconds'] ?? '0').toString()) ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'officeId': officeId,
    'date': date,
    'checkIn': checkIn,
    'checkOut': checkOut,
    'totalSeconds': totalSeconds,
  };
}

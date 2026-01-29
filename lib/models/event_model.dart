import 'package:cloud_firestore/cloud_firestore.dart';

class EventModel {
  final String id;
  final String studentId;
  final String type;
  final DateTime timestamp;

  EventModel({
    required this.id,
    required this.studentId,
    required this.type,
    required this.timestamp,
  });

  factory EventModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return EventModel(
      id: doc.id,
      studentId: data['studentId'] ?? '',
      type: data['type'] ?? 'positive',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'studentId': studentId,
      'type': type,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  bool get isPositive => type == 'positive';
  bool get isNegative => type == 'negative';
}
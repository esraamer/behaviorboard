import 'package:cloud_firestore/cloud_firestore.dart';

class SessionModel {
  final String id;
  final String dateISO;
  final String title;
  final bool isActive;
  final DateTime createdAt;

  SessionModel({
    required this.id,
    required this.dateISO,
    required this.title,
    required this.isActive,
    required this.createdAt,
  });

  factory SessionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SessionModel(
      id: doc.id,
      dateISO: data['dateISO'] ?? '',
      title: data['title'] ?? '',
      isActive: data['isActive'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'dateISO': dateISO,
      'title': title,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  String get displayDate {
    try {
      final date = DateTime.parse(dateISO);
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateISO;
    }
  }
}
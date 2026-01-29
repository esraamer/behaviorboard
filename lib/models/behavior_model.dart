import 'package:cloud_firestore/cloud_firestore.dart';

class BehaviorModel {
  final String id;
  final String title;
  final String type; // 'positive' or 'negative'
  final int points;
  final bool isActive;
  final String ownerId;
  final DateTime createdAt;

  BehaviorModel({
    required this.id,
    required this.title,
    required this.type,
    required this.points,
    required this.isActive,
    required this.ownerId,
    required this.createdAt,
  });

  factory BehaviorModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return BehaviorModel(
      id: doc.id,
      title: data['title'] as String? ?? '',
      type: data['type'] as String? ?? 'positive',
      points: (data['points'] as num?)?.toInt() ?? 0,
      isActive: data['isActive'] as bool? ?? true,
      ownerId: data['ownerId'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
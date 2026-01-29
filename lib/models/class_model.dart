import 'package:cloud_firestore/cloud_firestore.dart';

class ClassModel {
  final String id;
  final String ownerId;
  final String className;
  final String grade;
  final String section;
  final DateTime createdAt;

  ClassModel({
    required this.id,
    required this.ownerId,
    required this.className,
    required this.grade,
    required this.section,
    required this.createdAt,
  });

  factory ClassModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClassModel(
      id: doc.id,
      ownerId: data['ownerId'] ?? '',
      className: data['className'] ?? '',
      grade: data['grade'] ?? '',
      section: data['section'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'ownerId': ownerId,
      'className': className,
      'grade': grade,
      'section': section,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  String get displayName {
    if (section.isNotEmpty) {
      return '$className - Grade $grade ($section)';
    }
    return '$className - Grade $grade';
  }
}
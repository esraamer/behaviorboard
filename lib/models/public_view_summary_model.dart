import 'package:cloud_firestore/cloud_firestore.dart';
import 'public_student_model.dart';

class PublicViewSummaryModel {
  final bool isShared;
  final String shareCode;
  final String className;
  final String dateISO;
  final String rewardGoal;
  final List<PublicStudentModel> students;
  final int totalPositive;
  final int totalNegative;

  PublicViewSummaryModel({
    required this.isShared,
    required this.shareCode,
    required this.className,
    required this.dateISO,
    required this.rewardGoal,
    required this.students,
    required this.totalPositive,
    required this.totalNegative,
  });

  factory PublicViewSummaryModel.fromFirestore(DocumentSnapshot doc) {
    if (!doc.exists) {
      return PublicViewSummaryModel(
        isShared: false,
        shareCode: '',
        className: '',
        dateISO: '',
        rewardGoal: '',
        students: [],
        totalPositive: 0,
        totalNegative: 0,
      );
    }

    final data = doc.data() as Map<String, dynamic>;

    final studentsList = (data['students'] as List?)
            ?.map((item) =>
                PublicStudentModel.fromMap(item as Map<String, dynamic>))
            .toList() ??
        [];

    return PublicViewSummaryModel(
      isShared: data['isShared'] ?? false,
      shareCode: data['shareCode'] ?? '',
      className: data['className'] ?? '',
      dateISO: data['dateISO'] ?? '',
      rewardGoal: data['rewardGoal'] ?? '',
      students: studentsList,
      totalPositive: data['totalPositive'] ?? 0,
      totalNegative: data['totalNegative'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'isShared': isShared,
      'shareCode': shareCode,
      'className': className,
      'dateISO': dateISO,
      'rewardGoal': rewardGoal,
      'students': students.map((s) => s.toMap()).toList(),
      'totalPositive': totalPositive,
      'totalNegative': totalNegative,
    };
  }
}
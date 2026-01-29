import 'student_model.dart';

class StudentStatusModel {
  final StudentModel student;
  final int positiveCount;
  final int negativeCount;
  final String? currentReward;
  final String? currentConsequence;
  final String? nextReward;
  final String? nextConsequence;
  final int? nextRewardAt;
  final int? nextConsequenceAt;

  StudentStatusModel({
    required this.student,
    required this.positiveCount,
    required this.negativeCount,
    this.currentReward,
    this.currentConsequence,
    this.nextReward,
    this.nextConsequence,
    this.nextRewardAt,
    this.nextConsequenceAt,
  });

  bool get isAtRisk => negativeCount >= 3;
  bool get hasReward => currentReward != null;
  bool get hasConsequence => currentConsequence != null;

  int get netScore => positiveCount - negativeCount;
}
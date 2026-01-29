import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/rule_config_model.dart';
import '../models/student_model.dart';
import '../models/student_status_model.dart';
import '../models/event_model.dart';

class RulesService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  DocumentReference _rulesDoc(String classId) {
    return _firestore
        .collection('classes')
        .doc(classId)
        .collection('rules')
        .doc('config');
  }

  Future<RuleConfigModel> getRulesForClass(String classId) async {
    final doc = await _rulesDoc(classId).get();
    return RuleConfigModel.fromFirestore(doc);
  }

  Stream<RuleConfigModel> getRulesStream(String classId) {
    return _rulesDoc(classId).snapshots().map((doc) {
      return RuleConfigModel.fromFirestore(doc);
    });
  }

  Future<void> saveRules({
    required String classId,
    required RuleConfigModel rules,
  }) async {
    await _rulesDoc(classId).set(rules.toFirestore());
  }

  Future<void> initializeDefaultRules(String classId) async {
    final doc = await _rulesDoc(classId).get();
    if (!doc.exists) {
      await saveRules(
        classId: classId,
        rules: RuleConfigModel.defaultConfig(),
      );
    }
  }

  StudentStatusModel evaluateStudent({
    required StudentModel student,
    required List<EventModel> events,
    required RuleConfigModel rules,
  }) {
    int positiveCount = 0;
    int negativeCount = 0;

    for (final event in events) {
      if (event.studentId == student.id) {
        if (event.type == 'positive') {
          positiveCount++;
        } else if (event.type == 'negative') {
          negativeCount++;
        }
      }
    }

    final currentReward = rules.getRewardForCount(positiveCount);
    final currentConsequence = rules.getConsequenceForCount(negativeCount);

    final nextPositiveThreshold = rules.getNextPositiveThreshold(positiveCount);
    final nextNegativeThreshold = rules.getNextNegativeThreshold(negativeCount);

    return StudentStatusModel(
      student: student,
      positiveCount: positiveCount,
      negativeCount: negativeCount,
      currentReward: currentReward,
      currentConsequence: currentConsequence,
      nextReward: nextPositiveThreshold?.action,
      nextConsequence: nextNegativeThreshold?.action,
      nextRewardAt: nextPositiveThreshold?.count,
      nextConsequenceAt: nextNegativeThreshold?.count,
    );
  }

  List<StudentStatusModel> evaluateAllStudents({
    required List<StudentModel> students,
    required List<EventModel> events,
    required RuleConfigModel rules,
  }) {
    return students.map((student) {
      return evaluateStudent(
        student: student,
        events: events,
        rules: rules,
      );
    }).toList();
  }

  List<StudentStatusModel> getTopPerformers(
    List<StudentStatusModel> statuses,
    int limit,
  ) {
    final sorted = List<StudentStatusModel>.from(statuses);
    sorted.sort((a, b) => b.positiveCount.compareTo(a.positiveCount));
    return sorted.take(limit).toList();
  }

  List<StudentStatusModel> getAtRiskStudents(
    List<StudentStatusModel> statuses,
  ) {
    return statuses.where((s) => s.isAtRisk).toList()
      ..sort((a, b) => b.negativeCount.compareTo(a.negativeCount));
  }

  List<StudentStatusModel> getStudentsWithActions(
    List<StudentStatusModel> statuses,
  ) {
    return statuses
        .where((s) => s.hasReward || s.hasConsequence)
        .toList()
      ..sort((a, b) => b.netScore.compareTo(a.netScore));
  }
}
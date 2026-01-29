import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_model.dart';
import '../models/event_model.dart';
import '../models/public_view_summary_model.dart';
import '../models/public_student_model.dart';

class PublicViewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  DocumentReference _summaryDoc(String classId, String sessionId) {
    return _firestore
        .collection('classes')
        .doc(classId)
        .collection('sessions')
        .doc(sessionId)
        .collection('publicView')
        .doc('summary');
  }

  String _generateShareCode() {
    final random = Random();
    final code = random.nextInt(900000) + 100000;
    return code.toString();
  }

  String _getDisplayName(String fullName) {
    final parts = fullName.trim().split(' ');
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts[0];
    final firstName = parts[0];
    final lastInitial = parts.last.isNotEmpty ? parts.last[0].toUpperCase() : '';
    return '$firstName $lastInitial.';
  }

  Future<String> enableSharing({
    required String classId,
    required String sessionId,
    required String className,
    required String dateISO,
    required List<StudentModel> students,
    required List<EventModel> events,
    String rewardGoal = 'Class reward at 100 points!',
  }) async {
    final shareCode = _generateShareCode();

    final publicStudents = students.map((student) {
      final studentEvents = events.where((e) => e.studentId == student.id);
      final positiveCount =
          studentEvents.where((e) => e.type == 'positive').length;
      final negativeCount =
          studentEvents.where((e) => e.type == 'negative').length;

      return PublicStudentModel(
        displayName: _getDisplayName(student.name),
        positiveCount: positiveCount,
        statusLabel: PublicStudentModel.getStatusLabel(negativeCount),
      );
    }).toList();

    final totalPositive = events.where((e) => e.type == 'positive').length;
    final totalNegative = events.where((e) => e.type == 'negative').length;

    final summary = PublicViewSummaryModel(
      isShared: true,
      shareCode: shareCode,
      className: className,
      dateISO: dateISO,
      rewardGoal: rewardGoal,
      students: publicStudents,
      totalPositive: totalPositive,
      totalNegative: totalNegative,
    );

    await _summaryDoc(classId, sessionId).set(summary.toFirestore());

    return shareCode;
  }

  Future<void> disableSharing({
    required String classId,
    required String sessionId,
  }) async {
    await _summaryDoc(classId, sessionId).update({
      'isShared': false,
    });
  }

  Future<void> updateSummary({
    required String classId,
    required String sessionId,
    required List<StudentModel> students,
    required List<EventModel> events,
  }) async {
    final doc = await _summaryDoc(classId, sessionId).get();
    if (!doc.exists) return;

    final currentSummary = PublicViewSummaryModel.fromFirestore(doc);
    if (!currentSummary.isShared) return;

    final publicStudents = students.map((student) {
      final studentEvents = events.where((e) => e.studentId == student.id);
      final positiveCount =
          studentEvents.where((e) => e.type == 'positive').length;
      final negativeCount =
          studentEvents.where((e) => e.type == 'negative').length;

      return PublicStudentModel(
        displayName: _getDisplayName(student.name),
        positiveCount: positiveCount,
        statusLabel: PublicStudentModel.getStatusLabel(negativeCount),
      );
    }).toList();

    final totalPositive = events.where((e) => e.type == 'positive').length;
    final totalNegative = events.where((e) => e.type == 'negative').length;

    await _summaryDoc(classId, sessionId).update({
      'students': publicStudents.map((s) => s.toMap()).toList(),
      'totalPositive': totalPositive,
      'totalNegative': totalNegative,
    });
  }

  Future<PublicViewSummaryModel?> getSummaryByShareCode(
      String shareCode) async {
    final querySnapshot = await _firestore
        .collectionGroup('publicView')
        .where('shareCode', isEqualTo: shareCode)
        .where('isShared', isEqualTo: true)
        .limit(1)
        .get();

    if (querySnapshot.docs.isEmpty) return null;

    return PublicViewSummaryModel.fromFirestore(querySnapshot.docs.first);
  }

  Stream<PublicViewSummaryModel?> getSummaryStreamByShareCode(
      String shareCode) {
    return _firestore
        .collectionGroup('publicView')
        .where('shareCode', isEqualTo: shareCode)
        .where('isShared', isEqualTo: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      return PublicViewSummaryModel.fromFirestore(snapshot.docs.first);
    });
  }

  Stream<PublicViewSummaryModel> getSummaryStream(
      String classId, String sessionId) {
    return _summaryDoc(classId, sessionId).snapshots().map((doc) {
      return PublicViewSummaryModel.fromFirestore(doc);
    });
  }

  Future<bool> isSessionShared(String classId, String sessionId) async {
    final doc = await _summaryDoc(classId, sessionId).get();
    if (!doc.exists) return false;
    final summary = PublicViewSummaryModel.fromFirestore(doc);
    return summary.isShared;
  }
}
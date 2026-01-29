import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/behavior_model.dart';
import '../models/student_model.dart';

class LogService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _logsCollection(String classId) {
    return _firestore.collection('classes').doc(classId).collection('logs');
  }

  String _requireUserId() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('User must be signed in');
    }
    return uid;
  }

  Future<void> addBehaviorLog({
    required String classId,
    required StudentModel student,
    required BehaviorModel behavior,
    String? note,
  }) async {
    final ownerId = _requireUserId();

    await _logsCollection(classId).add({
      'studentId': student.id,
      'studentName': student.name,
      'behaviorId': behavior.id,
      'behaviorTitle': behavior.title,
      'type': behavior.type,
      'points': behavior.points,
      'note': note,
      'ownerId': ownerId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
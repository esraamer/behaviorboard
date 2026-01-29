import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/student_model.dart';

class StudentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _studentsCollection(
    String classId,
  ) {
    return _firestore.collection('classes').doc(classId).collection('students');
  }

  String _requireUserId() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('User must be signed in');
    }
    return uid;
  }

  Stream<List<StudentModel>> getStudentsForClass(String classId) {
    return _studentsCollection(classId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => StudentModel.fromFirestore(doc))
          .toList();
    });
  }

  String _cleanName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length < 2) {
      throw ArgumentError('Student name must be at least 2 characters.');
    }
    return trimmed;
  }

  Future<void> addStudent({
    required String classId,
    required String name,
  }) async {
    final ownerId = _requireUserId();
    final cleanedName = _cleanName(name);

    await _studentsCollection(classId).add({
      'name': cleanedName,
      'normalizedName': cleanedName.toLowerCase(),
      'createdAt': FieldValue.serverTimestamp(),
      'ownerId': ownerId,
    });
  }

  Future<void> deleteStudent({
    required String classId,
    required String studentId,
  }) async {
    _requireUserId();
    await _studentsCollection(classId).doc(studentId).delete();
  }

  Future<void> updateStudent({
    required String classId,
    required String studentId,
    required String name,
  }) async {
    _requireUserId();
    final cleanedName = _cleanName(name);

    await _studentsCollection(classId).doc(studentId).update({
      'name': cleanedName,
      'normalizedName': cleanedName.toLowerCase(),
    });
  }
}
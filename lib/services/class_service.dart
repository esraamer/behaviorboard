import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/class_model.dart';

class ClassService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _currentUserId => _auth.currentUser?.uid;

  CollectionReference get _classesCollection =>
      _firestore.collection('classes');

  Stream<List<ClassModel>> watchMyClasses() {
    final userId = _currentUserId;
    if (userId == null) {
      return Stream.value([]);
    }

    return _classesCollection
        .where('ownerId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => ClassModel.fromFirestore(doc)).toList(),
        );
  }

  Future<void> addClass({
    required String className,
    required String grade,
    required String section,
  }) async {
    final userId = _currentUserId;
    if (userId == null) {
      throw Exception('User must be logged in to add a class');
    }

    await _classesCollection.add({
      'ownerId': userId,
      'className': className,
      'grade': grade,
      'section': section,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteClass(String classId) async {
    await _classesCollection.doc(classId).delete();
  }

  Future<void> updateClass({
    required String classId,
    required String className,
    required String grade,
    required String section,
  }) async {
    await _classesCollection.doc(classId).update({
      'className': className,
      'grade': grade,
      'section': section,
    });
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/behavior_model.dart';

class BehaviorService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _collection(String classId) {
    return _firestore.collection('classes').doc(classId).collection('behaviors');
  }

  String _requireUserId() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('User must be signed in');
    }
    return uid;
  }

  Stream<List<BehaviorModel>> watchBehaviors(String classId) {
    return _collection(classId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(BehaviorModel.fromFirestore).toList(),
        );
  }

  Stream<List<BehaviorModel>> watchActiveBehaviors(String classId) {
    return _collection(classId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      final behaviors = snapshot.docs.map(BehaviorModel.fromFirestore).toList();
      behaviors.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
      return behaviors;
    });
  }

  Future<void> addBehavior({
    required String classId,
    required String title,
    required String type,
    required int points,
  }) async {
    final ownerId = _requireUserId();
    final trimmedTitle = title.trim();
    if (trimmedTitle.length < 2) {
      throw ArgumentError('Behavior title must be at least 2 characters.');
    }
    if (points == 0) {
      throw ArgumentError('Points cannot be zero.');
    }
    if (type != 'positive' && type != 'negative') {
      throw ArgumentError("Type must be 'positive' or 'negative'.");
    }

    await _collection(classId).add({
      'title': trimmedTitle,
      'type': type,
      'points': points,
      'isActive': true,
      'ownerId': ownerId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setBehaviorActive({
    required String classId,
    required String behaviorId,
    required bool isActive,
  }) async {
    _requireUserId();
    await _collection(classId).doc(behaviorId).update({
      'isActive': isActive,
    });
  }

  Future<void> deleteBehavior({
    required String classId,
    required String behaviorId,
  }) async {
    _requireUserId();
    await _collection(classId).doc(behaviorId).delete();
  }
}
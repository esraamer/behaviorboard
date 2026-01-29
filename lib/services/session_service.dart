import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/session_model.dart';

class SessionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference _sessionsCollection(String classId) {
    return _firestore.collection('classes').doc(classId).collection('sessions');
  }

  Stream<List<SessionModel>> getSessionsForClass(String classId) {
    return _sessionsCollection(classId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => SessionModel.fromFirestore(doc))
          .toList();
    });
  }

  Future<SessionModel?> getActiveSessionForToday(String classId) async {
    final today = DateTime.now();
    final dateISO = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final snapshot = await _sessionsCollection(classId)
        .where('dateISO', isEqualTo: dateISO)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return SessionModel.fromFirestore(snapshot.docs.first);
  }

  Future<bool> hasActiveSessionToday(String classId) async {
    final session = await getActiveSessionForToday(classId);
    return session != null;
  }

  Future<String> startSession({
    required String classId,
    required String title,
  }) async {
    final today = DateTime.now();
    final dateISO = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final hasActive = await hasActiveSessionToday(classId);
    if (hasActive) {
      throw Exception('An active session already exists for today');
    }

    final session = SessionModel(
      id: '',
      dateISO: dateISO,
      title: title,
      isActive: true,
      createdAt: DateTime.now(),
    );

    final doc = await _sessionsCollection(classId).add(session.toFirestore());
    return doc.id;
  }

  Future<void> endSession({
    required String classId,
    required String sessionId,
  }) async {
    await _sessionsCollection(classId).doc(sessionId).update({
      'isActive': false,
    });
  }

  Future<void> deleteSession({
    required String classId,
    required String sessionId,
  }) async {
    await _sessionsCollection(classId).doc(sessionId).delete();
  }
}
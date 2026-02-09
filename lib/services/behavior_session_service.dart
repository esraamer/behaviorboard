// File: lib/services/behavior_session_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BehaviorSessionService {
  final _db = FirebaseFirestore.instance;

  String _requireUserId() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw Exception('User not authenticated');
    }
    return uid;
  }

  /// Creates or returns today's behavior session for a class + slot
  Future<DocumentReference<Map<String, dynamic>>> startOrGetSession({
    required String classId,
    required String slotId,

    // ✅ NEW (optional, for nice History titles)
    String? sessionLabel, // e.g. "Grade 8A • English"
    String? slotLabel,    // e.g. "08:00–08:40" OR "Manual"
  }) async {
    final uid = _requireUserId();
    final today = DateTime.now();
    final dayKey = '${today.year}-${today.month}-${today.day}';

    final sessionsCol =
        _db.collection('classes').doc(classId).collection('sessions');

    // Reuse an active session for this class+slot+day
    final query = await sessionsCol
        .where('slotId', isEqualTo: slotId)
        .where('dayKey', isEqualTo: dayKey)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      final ref = query.docs.first.reference;

      // ✅ If label is missing, patch it once (safe, merge)
      final data = query.docs.first.data();
      final needsLabel =
          (data['sessionLabel'] == null || (data['sessionLabel'] as String).trim().isEmpty);

      if (needsLabel && (sessionLabel != null || slotLabel != null)) {
        await ref.set({
          if (sessionLabel != null) 'sessionLabel': sessionLabel,
          if (slotLabel != null) 'slotLabel': slotLabel,
        }, SetOptions(merge: true));
      }

      return ref;
    }

    // Create a new session doc under the class
    final docRef = sessionsCol.doc(); // generate id now

    final payload = <String, dynamic>{
      'ownerId': uid,
      'classId': classId,
      'slotId': slotId,
      'dayKey': dayKey,
      'startedAt': FieldValue.serverTimestamp(),
      'endedAt': null,
      'isActive': true,

      // ✅ NEW fields (optional)
      if (sessionLabel != null) 'sessionLabel': sessionLabel,
      if (slotLabel != null) 'slotLabel': slotLabel,
    };

    await docRef.set(payload);
    return docRef;
  }

  Future<void> endSession({
    required String classId,
    required String sessionId,
  }) async {
    _requireUserId(); // ensures user is signed in

    await _db
        .collection('classes')
        .doc(classId)
        .collection('sessions')
        .doc(sessionId)
        .set({
      'isActive': false,
      'endedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

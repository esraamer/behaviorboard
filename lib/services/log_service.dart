// File: lib/services/log_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/behavior_model.dart';
import '../models/student_model.dart';

class LogService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _requireUserId() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('User must be signed in');
    return uid;
  }

  DocumentReference<Map<String, dynamic>> _sessionDoc({
    required String classId,
    required String sessionId,
  }) {
    return _firestore
        .collection('classes')
        .doc(classId)
        .collection('sessions')
        .doc(sessionId);
  }

  CollectionReference<Map<String, dynamic>> _eventsCol({
    required String classId,
    required String sessionId,
  }) {
    return _sessionDoc(classId: classId, sessionId: sessionId)
        .collection('events');
  }

  /// Picks a reasonable "occurredAt" inside the class session.
  /// - If startedAt & endedAt exist -> midpoint
  /// - If only startedAt -> startedAt
  /// - Else -> null (caller will fallback)
  Timestamp? _inferOccurredAtFromSession(Map<String, dynamic>? sessionData) {
    if (sessionData == null) return null;

    final started = sessionData['startedAt'];
    final ended = sessionData['endedAt'];

    DateTime? s;
    DateTime? e;

    if (started is Timestamp) s = started.toDate();
    if (ended is Timestamp) e = ended.toDate();

    if (s != null && e != null) {
      final midMillis = s.millisecondsSinceEpoch +
          ((e.millisecondsSinceEpoch - s.millisecondsSinceEpoch) ~/ 2);
      return Timestamp.fromMillisecondsSinceEpoch(midMillis);
    }

    if (s != null) return Timestamp.fromDate(s);

    return null;
  }

  Future<void> addBehaviorLog({
    required String classId,
    required String sessionId,
    required StudentModel student,
    required BehaviorModel behavior,
    String? note, // optional
    DateTime? occurredAt, // optional override (rare)
  }) async {
    _requireUserId();

    final sessionRef = _sessionDoc(classId: classId, sessionId: sessionId);

    // 1) Decide occurredAt
    Timestamp occurredTs;
    if (occurredAt != null) {
      occurredTs = Timestamp.fromDate(occurredAt);
    } else {
      Timestamp? inferred;
      try {
        final sessionSnap = await sessionRef.get();
        inferred = _inferOccurredAtFromSession(sessionSnap.data());
      } catch (_) {
        // ignore, fallback below
      }
      // Fallback to "now" if we couldn't infer.
      occurredTs = inferred ?? Timestamp.now();
    }

    final cleanNote = (note ?? '').trim();

    // 2) Prepare event data
    final data = <String, dynamic>{
      'classId': classId,
      'sessionId': sessionId,
      'studentId': student.id,
      'studentName': student.name,
      'behaviorId': behavior.id,
      'behaviorTitle': behavior.title,
      'behaviorType': behavior.type, // "positive" / "negative"
      'points': behavior.points,

      // when teacher saved it
      'createdAt': FieldValue.serverTimestamp(),

      // when it "happened" (approx within the session)
      'occurredAt': occurredTs,
      if (cleanNote.isNotEmpty) 'note': cleanNote,
    };

    final isPositive = behavior.type == 'positive';
    final isNegative = behavior.type == 'negative';

    // 3) Write event + update cached session totals (fast History)
    final eventRef = _eventsCol(classId: classId, sessionId: sessionId).doc();

    await _firestore.runTransaction((tx) async {
      // add event
      tx.set(eventRef, data);

      // update session summary (merge)
      tx.set(
        sessionRef,
        {
          'lastEventAt': occurredTs,
          'netPoints': FieldValue.increment(behavior.points),
          'posCount': FieldValue.increment(isPositive ? 1 : 0),
          'negCount': FieldValue.increment(isNegative ? 1 : 0),
          'eventsCount': FieldValue.increment(1),
        },
        SetOptions(merge: true),
      );
    });
  }
}

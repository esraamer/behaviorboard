import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event_model.dart';

class EventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference _eventsCollection(String classId, String sessionId) {
    return _firestore
        .collection('classes')
        .doc(classId)
        .collection('sessions')
        .doc(sessionId)
        .collection('events');
  }

  Stream<List<EventModel>> getEventsForSession({
    required String classId,
    required String sessionId,
  }) {
    return _eventsCollection(classId, sessionId)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => EventModel.fromFirestore(doc)).toList();
    });
  }

  Stream<List<EventModel>> getEventsForStudent({
    required String classId,
    required String sessionId,
    required String studentId,
  }) {
    return _eventsCollection(classId, sessionId)
        .where('studentId', isEqualTo: studentId)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => EventModel.fromFirestore(doc)).toList();
    });
  }

  Future<String> addEvent({
    required String classId,
    required String sessionId,
    required String studentId,
    required String type,
  }) async {
    if (type != 'positive' && type != 'negative') {
      throw Exception('Event type must be "positive" or "negative"');
    }

    final event = EventModel(
      id: '',
      studentId: studentId,
      type: type,
      timestamp: DateTime.now(),
    );

    final doc = await _eventsCollection(classId, sessionId)
        .add(event.toFirestore());
    return doc.id;
  }

  Future<EventModel?> getLastEventForStudent({
    required String classId,
    required String sessionId,
    required String studentId,
  }) async {
    final snapshot = await _eventsCollection(classId, sessionId)
        .where('studentId', isEqualTo: studentId)
        .orderBy('timestamp', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return EventModel.fromFirestore(snapshot.docs.first);
  }

  Future<void> deleteEvent({
    required String classId,
    required String sessionId,
    required String eventId,
  }) async {
    await _eventsCollection(classId, sessionId).doc(eventId).delete();
  }

  Future<void> undoLastEventForStudent({
    required String classId,
    required String sessionId,
    required String studentId,
  }) async {
    final lastEvent = await getLastEventForStudent(
      classId: classId,
      sessionId: sessionId,
      studentId: studentId,
    );

    if (lastEvent != null) {
      await deleteEvent(
        classId: classId,
        sessionId: sessionId,
        eventId: lastEvent.id,
      );
    }
  }

  Map<String, int> calculateCounts(List<EventModel> events) {
    int positive = 0;
    int negative = 0;

    for (final event in events) {
      if (event.isPositive) {
        positive++;
      } else if (event.isNegative) {
        negative++;
      }
    }

    return {
      'positive': positive,
      'negative': negative,
    };
  }
}
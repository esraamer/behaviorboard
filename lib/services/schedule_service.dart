import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/schedule_slot_model.dart';

class ScheduleService {
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  ScheduleService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String _requireUserId() {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('You must be signed in.');
    }
    return uid;
  }

CollectionReference<Map<String, dynamic>> _collection() {
  final uid = _requireUserId();
  return _db.collection('users').doc(uid).collection('schedule');
}


  /// All schedule slots for a class (sorted by day then start time)
Stream<List<ScheduleSlotModel>> watchSchedule() {
  _requireUserId();

return _collection()
    .orderBy('dayOfWeek')
    .snapshots()
    .map((snap) {
      final list = snap.docs.map(ScheduleSlotModel.fromDoc).toList();

      // Sort locally by day, then start time (avoids composite index)
      list.sort((a, b) {
        final d = a.dayOfWeek.compareTo(b.dayOfWeek);
        if (d != 0) return d;
        return a.startMinutes.compareTo(b.startMinutes);
      });

      return list;
    });

}
/// Schedule slots for TODAY only (enabled), ordered by start time
Stream<List<ScheduleSlotModel>> watchTodaySchedule() {
  _requireUserId();

  // Dart: Monday=1 ... Sunday=7 (matches your model)
  final today = DateTime.now().weekday;

return _collection()
    .orderBy('dayOfWeek')
    .snapshots()
    .map((snap) {
      final list = snap.docs.map(ScheduleSlotModel.fromDoc).toList();

      // Local sort (so we don't need a composite index)
      list.sort((a, b) {
        final d = a.dayOfWeek.compareTo(b.dayOfWeek);
        if (d != 0) return d;
        return a.startMinutes.compareTo(b.startMinutes);
      });

      return list;
    });

}


  /// Add a slot (e.g., Monday 08:00–08:50 for this class)
  Future<void> addSlot({
    required String classId,
    required int dayOfWeek, // 1..7
    required int startMinutes,
    required int endMinutes,
    bool isEnabled = true,
  }) async {
    final uid = _requireUserId();

    if (dayOfWeek < 1 || dayOfWeek > 7) {
      throw ArgumentError('dayOfWeek must be 1..7');
    }
    if (startMinutes < 0 || startMinutes > 24 * 60) {
      throw ArgumentError('startMinutes out of range');
    }
    if (endMinutes < 0 || endMinutes > 24 * 60) {
      throw ArgumentError('endMinutes out of range');
    }
    if (endMinutes <= startMinutes) {
      throw ArgumentError('endMinutes must be after startMinutes');
    }

await _collection().add(
  ScheduleSlotModel(
    id: '',
    classId: classId, // stored as a FIELD now
    dayOfWeek: dayOfWeek,
    startMinutes: startMinutes,
    endMinutes: endMinutes,
    isEnabled: isEnabled,
    createdAt: null,
  ).toMap(ownerId: uid),
);

  }

  /// Enable/disable a slot (used for “holiday / canceled” later too)
  Future<void> setSlotEnabled({
    
    required String slotId,
    required bool isEnabled,
  }) async {
    _requireUserId();
    await _collection().doc(slotId).update({
      'isEnabled': isEnabled,
    });
  }

  Future<void> deleteSlot({
    
    required String slotId,
  }) async {
    _requireUserId();
    await _collection().doc(slotId).delete();
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

class ScheduleSlotModel {
  final String id;
  final String classId;

  /// 1 = Monday ... 7 = Sunday
  final int dayOfWeek;

  /// Minutes from midnight (e.g., 8:30 AM = 8*60 + 30 = 510)
  final int startMinutes;
  final int endMinutes;

  final bool isEnabled;

  final DateTime? createdAt;

  const ScheduleSlotModel({
    required this.id,
    required this.classId,
    required this.dayOfWeek,
    required this.startMinutes,
    required this.endMinutes,
    required this.isEnabled,
    required this.createdAt,
  });

  String get timeLabel {
    String fmt(int minutes) {
      final h = minutes ~/ 60;
      final m = minutes % 60;
      final hh = h.toString().padLeft(2, '0');
      final mm = m.toString().padLeft(2, '0');
      return '$hh:$mm';
    }

    return '${fmt(startMinutes)}–${fmt(endMinutes)}';
  }

factory ScheduleSlotModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data() ?? {};

  DateTime? readDate(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  return ScheduleSlotModel(
    id: doc.id,
    classId: (data['classId'] ?? '') as String, // now stored as a FIELD
    dayOfWeek: (data['dayOfWeek'] ?? 1) as int,
    startMinutes: (data['startMinutes'] ?? 0) as int,
    endMinutes: (data['endMinutes'] ?? 0) as int,
    isEnabled: (data['isEnabled'] ?? true) as bool,
    createdAt: readDate(data['createdAt']),
  );
}






  Map<String, dynamic> toMap({
    required String ownerId,
    bool includeServerTimestamp = true,
  }) {
    return {
      'ownerId': ownerId,
      'classId': classId,
      'dayOfWeek': dayOfWeek,
      'startMinutes': startMinutes,
      'endMinutes': endMinutes,
      'isEnabled': isEnabled,
      if (includeServerTimestamp) 'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

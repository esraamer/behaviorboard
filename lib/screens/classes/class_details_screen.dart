import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../history/class_history_screen.dart';
import '../behaviors/behavior_setup_screen.dart';
import '../students/student_list_screen.dart';
import '../tracking/class_behavior_tracker_screen.dart';

import '../../models/class_model.dart';
import '../../models/student_model.dart';
import '../../models/behavior_model.dart';

import '../../services/behavior_session_service.dart';
import '../../services/student_service.dart';
import '../../services/behavior_service.dart';
import '../../services/log_service.dart';

class ClassDetailsScreen extends StatelessWidget {
  final ClassModel classModel;

  const ClassDetailsScreen({super.key, required this.classModel});

  void _openStudents(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StudentListScreen(classModel: classModel),
      ),
    );
  }

  void _openBehaviors(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => BehaviorSetupScreen(classModel: classModel),
      ),
    );
  }

  // ✅ Start (or reuse) a session under classes/{classId}/sessions,
  // then open tracker using the real session id.
  Future<void> _openTracker(BuildContext context) async {
    try {
      final sessionRef = await BehaviorSessionService().startOrGetSession(
        classId: classModel.id,
        // no schedule slot here -> treat as manual
        slotId: 'manual',
      );

      if (!context.mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ClassBehaviorTrackerScreen(
            classModel: classModel,
            sessionId: sessionRef.id,
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start tracker: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(classModel.displayName)),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(classModel.displayName),
              subtitle: const Text('Class overview'),
            ),
          ),
          const SizedBox(height: 16),
          _ActionTile(
            icon: Icons.people,
            title: 'Students',
            subtitle: 'Manage roster and attendance',
            onTap: () => _openStudents(context),
          ),
          _ActionTile(
            icon: Icons.emoji_events,
            title: 'Behaviors',
            subtitle: 'Create positive or negative behaviors',
            onTap: () => _openBehaviors(context),
          ),
          _ActionTile(
            icon: Icons.touch_app,
            title: 'Tracker',
            subtitle: 'Log behaviors in real-time',
            onTap: () => _openTracker(context),
          ),
          _ActionTile(
            icon: Icons.edit_note_outlined,
            title: 'Manual entry',
            subtitle: 'Add behaviors later (with optional note)',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ManualBehaviorEntryScreen(
                    classModel: classModel,
                  ),
                ),
              );
            },
          ),
          _ActionTile(
            icon: Icons.history,
            title: 'History',
            subtitle: 'View sessions and summaries',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ClassHistoryScreen(classModel: classModel),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

// ---------------------------
// Manual behavior entry screen
// ---------------------------

class ManualBehaviorEntryScreen extends StatefulWidget {
  final ClassModel classModel;

  const ManualBehaviorEntryScreen({super.key, required this.classModel});

  @override
  State<ManualBehaviorEntryScreen> createState() =>
      _ManualBehaviorEntryScreenState();
}

class _ManualBehaviorEntryScreenState extends State<ManualBehaviorEntryScreen> {
  final _studentService = StudentService();
  final _behaviorService = BehaviorService();
  final _logService = LogService();

  DateTime _selectedDay = DateTime.now();
  String? _selectedSessionId; // classes/{classId}/sessions/{sessionId}

  StudentModel? _selectedStudent;
  BehaviorModel? _selectedBehavior;
  final TextEditingController _noteCtrl = TextEditingController();

  bool _saving = false;

  @override
void initState() {
  super.initState();
  final now = DateTime.now();
  _selectedDay = DateTime(now.year, now.month, now.day);

  // ✅ Better default: latest ended session (even if not today)
  Future.microtask(_autoSelectLatestEndedSessionOverall);
}

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';
  Future<void> _autoSelectLatestEndedSessionOverall() async {
  try {
    final snap = await FirebaseFirestore.instance
        .collection('classes')
        .doc(widget.classModel.id)
        .collection('sessions')
        .where('isActive', isEqualTo: false)
        .orderBy('endedAt', descending: true)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return;

    final doc = snap.docs.first;
    final data = doc.data();
    final dayKey = (data['dayKey'] ?? '').toString();

    // Try to set the day picker to match the session's dayKey
    DateTime? parsedDay;
    if (dayKey.isNotEmpty) {
      final parts = dayKey.split('-');
      if (parts.length == 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          parsedDay = DateTime(y, m, d);
        }
      }
    }

    if (!mounted) return;
    setState(() {
      if (parsedDay != null) _selectedDay = parsedDay!;
      _selectedSessionId = doc.id;
    });
  } catch (_) {
    // ignore
  }
}


  Future<void> _autoSelectLatestEndedSessionForDay() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('classes')
          .doc(widget.classModel.id)
          .collection('sessions')
          .where('dayKey', isEqualTo: _dayKey(_selectedDay))
          .where('isActive', isEqualTo: false)
          .orderBy('endedAt', descending: true)
          .limit(1)
          .get();

      if (snap.docs.isEmpty) return;

      if (!mounted) return;
      setState(() {
        _selectedSessionId = snap.docs.first.id;
      });
    } catch (_) {
      // If indexes aren’t ready yet, fail silently
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _sessionsForDayStream() {
    return FirebaseFirestore.instance
        .collection('classes')
        .doc(widget.classModel.id)
        .collection('sessions')
        .where('dayKey', isEqualTo: _dayKey(_selectedDay))
        .where('isActive', isEqualTo: false) // ✅ only ended sessions
        .orderBy('endedAt', descending: true)
        .snapshots();
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
    );

    if (picked == null) return;

    setState(() {
      _selectedDay = DateTime(picked.year, picked.month, picked.day);
      _selectedSessionId = null;
    });

    await _autoSelectLatestEndedSessionForDay();
  }

  /// ✅ Default session = latest session the student has events in.
  Future<void> _autoSelectLatestSessionForStudent(StudentModel student) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collectionGroup('events')
          .where('classId', isEqualTo: widget.classModel.id)
          .where('studentId', isEqualTo: student.id)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (snap.docs.isEmpty) return;

      final doc = snap.docs.first;

      // Path: classes/{classId}/sessions/{sessionId}/events/{eventId}
      final segments = doc.reference.path.split('/');
      final sessionsIndex = segments.indexOf('sessions');
      if (sessionsIndex == -1 || sessionsIndex + 1 >= segments.length) return;

      final sessionId = segments[sessionsIndex + 1];

      if (!mounted) return;
      setState(() {
        _selectedSessionId = sessionId;
      });
    } catch (_) {
      // ignore
    }
  }

  Future<void> _save() async {
    final student = _selectedStudent;
    final behavior = _selectedBehavior;

    if (student == null || behavior == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a student and a behavior first.')),
      );
      return;
    }

    if (_selectedSessionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pick a session for that day (or create one by tracking).',
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      // ✅ LogService already:
      // - stores note (if not empty)
      // - infers occurredAt inside the session
      // - updates session totals via batch
      await _logService.addBehaviorLog(
        classId: widget.classModel.id,
        sessionId: _selectedSessionId!,
        student: student,
        behavior: behavior,
        note: _noteCtrl.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved ✅')),
      );

      setState(() {
        _selectedBehavior = null;
        _noteCtrl.clear();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.classModel.className} • Manual entry'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // DAY
            OutlinedButton.icon(
              onPressed: _pickDay,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                'Day: ${_selectedDay.day}/${_selectedDay.month}/${_selectedDay.year}',
              ),
            ),

            const SizedBox(height: 12),

            // SESSION (for selected day)
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _sessionsForDayStream(),
              builder: (context, snap) {
                final docs = snap.data?.docs ?? [];

                final items = docs.map((d) {
                  final data = d.data();
                  final slotId = (data['slotId'] ?? '').toString();
                  final label =
                      slotId.isNotEmpty ? 'Slot: $slotId' : 'Session';

                  return DropdownMenuItem<String>(
                    value: d.id,
                    child: Text(label),
                  );
                }).toList();

                // ✅ ensure selected value exists in items
                final selected = (_selectedSessionId != null &&
                        docs.any((d) => d.id == _selectedSessionId))
                    ? _selectedSessionId
                    : null;

                return DropdownButtonFormField<String>(
                  value: selected,
                  items: items,
                  onChanged: (v) => setState(() => _selectedSessionId = v),
                  decoration: InputDecoration(
                    labelText: 'Session (ended sessions only)',
                    border: const OutlineInputBorder(),
                    helperText: docs.isEmpty
                        ? 'No ended sessions found for this day.'
                        : null,
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // STUDENT (fixed: bind selected by id)
            StreamBuilder<List<StudentModel>>(
              stream: _studentService.getStudentsForClass(widget.classModel.id),
              builder: (context, snap) {
                final students = snap.data ?? [];

                StudentModel? selectedInList;
                if (_selectedStudent != null) {
                  for (final s in students) {
                    if (s.id == _selectedStudent!.id) {
                      selectedInList = s;
                      break;
                    }
                  }
                }

                return DropdownButtonFormField<StudentModel>(
                  value: selectedInList,
                  items: students
                      .map(
                        (s) => DropdownMenuItem<StudentModel>(
                          value: s,
                          child: Text(s.name),
                        ),
                      )
                      .toList(),
                  onChanged: (v) async {
                    if (v == null) return;
                    setState(() => _selectedStudent = v);
                    await _autoSelectLatestSessionForStudent(v);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Student',
                    border: OutlineInputBorder(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // BEHAVIOR (fixed: bind selected by id)
            StreamBuilder<List<BehaviorModel>>(
              stream:
                  _behaviorService.watchActiveBehaviors(widget.classModel.id),
              builder: (context, snap) {
                final behaviors = snap.data ?? [];

                BehaviorModel? selectedInList;
                if (_selectedBehavior != null) {
                  for (final b in behaviors) {
                    if (b.id == _selectedBehavior!.id) {
                      selectedInList = b;
                      break;
                    }
                  }
                }

                return DropdownButtonFormField<BehaviorModel>(
                  value: selectedInList,
                  items: behaviors
                      .map(
                        (b) => DropdownMenuItem<BehaviorModel>(
                          value: b,
                          child: Text(
                            '${b.title} (${b.points > 0 ? '+${b.points}' : b.points})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedBehavior = v),
                  decoration: const InputDecoration(
                    labelText: 'Behavior',
                    border: OutlineInputBorder(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // NOTE
            TextField(
              controller: _noteCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Optional note',
                hintText: 'E.g., “End of day note…”',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: cs.onPrimary,
                        ),
                      )
                    : const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

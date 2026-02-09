// File: lib/screens/tracking/class_behavior_tracker_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/behavior_model.dart';
import '../../models/class_model.dart';
import '../../models/student_model.dart';
import '../../services/behavior_service.dart';
import '../../services/log_service.dart';
import '../../services/student_service.dart';
import '../../services/behavior_session_service.dart';

class ClassBehaviorTrackerScreen extends StatelessWidget {
  final ClassModel classModel;
  final String sessionId;

  // Services
  final StudentService _studentService = StudentService();
  final BehaviorService _behaviorService = BehaviorService();
  final LogService _logService = LogService();

  ClassBehaviorTrackerScreen({
    super.key,
    required this.classModel,
    required this.sessionId,
  });

  Future<void> _logBehavior(
    BuildContext context,
    StudentModel student,
    BehaviorModel behavior,
  ) async {
    try {
      await _logService.addBehaviorLog(
        classId: classModel.id,
        sessionId: sessionId,
        student: student,
        behavior: behavior,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Last action saved ✅'),
            duration: Duration(milliseconds: 1200),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error logging behavior: $e')),
        );
      }
    }
  }

  Future<void> _confirmAndEndSession(
    BuildContext context, {
    required bool isActive,
  }) async {
    if (!isActive) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('End session?'),
        content: const Text(
          'This will stop tracking for this session.\nYou can start a new one later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('End'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await BehaviorSessionService().endSession(
        classId: classModel.id,
        sessionId: sessionId,
      );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session ended ✅')),
      );

      Navigator.of(context).pop(); // back to dashboard
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to end session: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtitleStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        );

    // ✅ Single source of truth: session doc
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('classes')
          .doc(classModel.id)
          .collection('sessions')
          .doc(sessionId)
          .snapshots(),
      builder: (context, sessionSnap) {
        if (!sessionSnap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final sessionData = sessionSnap.data!.data();
        final bool isActive = sessionData?['isActive'] == true;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${classModel.className} tracker'),
                Text(
                  'Grade ${classModel.grade}${classModel.section.isNotEmpty ? ' - ${classModel.section}' : ''}',
                  style: subtitleStyle,
                ),
              ],
            ),
            actions: [
              // ✅ LIVE / ENDED badge
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Chip(
                  label: Text(isActive ? 'LIVE' : 'ENDED'),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: isActive
                      ? Theme.of(context).colorScheme.primaryContainer
                      : Theme.of(context).colorScheme.surfaceVariant,
                ),
              ),

              // ✅ Disable End if already ended
              TextButton.icon(
                onPressed: isActive
                    ? () => _confirmAndEndSession(context, isActive: isActive)
                    : null,
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('End'),
              ),
              const SizedBox(width: 8),
            ],
          ),

          // Existing content, now receives isActive (used in Step A later)
          body: _buildTrackerContent(context, isActive: isActive),
        );
      },
    );
  }

  Widget _buildTrackerContent(BuildContext context, {required bool isActive}) {
    return StreamBuilder<List<StudentModel>>(
      stream: _studentService.getStudentsForClass(classModel.id),
      builder: (context, studentSnapshot) {
        if (studentSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (studentSnapshot.hasError) {
          return Center(
            child: Text('Error loading students: ${studentSnapshot.error}'),
          );
        }

        final students = studentSnapshot.data ?? [];
        if (students.isEmpty) {
          return const _EmptyState(
            icon: Icons.people_outline,
            message: 'Add students before tracking behaviors.',
          );
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('classes')
              .doc(classModel.id)
              .collection('sessions')
              .doc(sessionId)
              .collection('events')
              .snapshots(),
          builder: (context, eventsSnap) {
            if (eventsSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (eventsSnap.hasError) {
              return Center(
                child: Text(
                  'Error loading session events: ${eventsSnap.error}',
                ),
              );
            }

            // studentId -> (pos, neg, net)
            final Map<String, ({int pos, int neg, int net})> scoreByStudent = {};

            for (final doc in eventsSnap.data?.docs ?? []) {
              final data = doc.data();

              final studentId = (data['studentId'] ?? '') as String;
              if (studentId.isEmpty) continue;

              final pointsRaw = data['points'];
              final int points = pointsRaw is int
                  ? pointsRaw
                  : (pointsRaw is num ? pointsRaw.toInt() : 0);

              final type = (data['behaviorType'] ?? '') as String;

              final current = scoreByStudent[studentId] ?? (pos: 0, neg: 0, net: 0);

              final newPos = current.pos + (type == 'positive' ? 1 : 0);
              final newNeg = current.neg + (type == 'negative' ? 1 : 0);
              final newNet = current.net + points;

              scoreByStudent[studentId] = (pos: newPos, neg: newNeg, net: newNet);
            }

            return StreamBuilder<List<BehaviorModel>>(
              stream: _behaviorService.watchActiveBehaviors(classModel.id),
              builder: (context, behaviorSnapshot) {
                if (behaviorSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (behaviorSnapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading behaviors: ${behaviorSnapshot.error}',
                    ),
                  );
                }

                final behaviors = behaviorSnapshot.data ?? [];
                if (behaviors.isEmpty) {
                  return const _EmptyState(
                    icon: Icons.emoji_events_outlined,
                    message:
                        'No active behaviors yet. Add one first to start tracking.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12.0),
                  itemCount: students.length,
                  itemBuilder: (context, index) {
                    final student = students[index];
                    final sc = scoreByStudent[student.id] ?? (pos: 0, neg: 0, net: 0);

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    student.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                Chip(
                                  label: Text('Net ${sc.net}'),
                                  visualDensity: VisualDensity.compact,
                                ),
                                const SizedBox(width: 8),
                                Chip(
                                  label: Text('+${sc.pos}'),
                                  visualDensity: VisualDensity.compact,
                                ),
                                const SizedBox(width: 6),
                                Chip(
                                  label: Text('-${sc.neg}'),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: behaviors.map((behavior) {
                                final cs = Theme.of(context).colorScheme;
                                final isPositive = behavior.type == 'positive';

                                return FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: isPositive
                                        ? cs.primaryContainer
                                        : cs.errorContainer,
                                    foregroundColor: isPositive
                                        ? cs.onPrimaryContainer
                                        : cs.onErrorContainer,
                                  ),

                                  // ✅ (Step A will also use isActive to lock buttons)
                                  onPressed: () => _logBehavior(
                                    context,
                                    student,
                                    behavior,
                                  ),
                                  child: Text(
                                    '${behavior.title} (${behavior.points > 0 ? '+${behavior.points}' : behavior.points})',
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyState({
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 80,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.grey,
                ),
          ),
        ],
      ),
    );
  }
}

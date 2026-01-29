import 'package:flutter/material.dart';

import '../../models/behavior_model.dart';
import '../../models/class_model.dart';
import '../../models/student_model.dart';
import '../../services/behavior_service.dart';
import '../../services/log_service.dart';
import '../../services/student_service.dart';

class ClassBehaviorTrackerScreen extends StatelessWidget {
  final ClassModel classModel;
  final StudentService _studentService = StudentService();
  final BehaviorService _behaviorService = BehaviorService();
  final LogService _logService = LogService();

  ClassBehaviorTrackerScreen({
    super.key,
    required this.classModel,
  });

  Future<void> _logBehavior(
    BuildContext context,
    StudentModel student,
    BehaviorModel behavior,
  ) async {
    try {
      await _logService.addBehaviorLog(
        classId: classModel.id,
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

  @override
  Widget build(BuildContext context) {
    final subtitleStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        );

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
      ),
      body: StreamBuilder<List<StudentModel>>(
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
            return _EmptyState(
              icon: Icons.people_outline,
              message: 'Add students before tracking behaviors.',
            );
          }

          return StreamBuilder<List<BehaviorModel>>(
            stream: _behaviorService.watchActiveBehaviors(classModel.id),
            builder: (context, behaviorSnapshot) {
              if (behaviorSnapshot.connectionState ==
                  ConnectionState.waiting) {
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
                return _EmptyState(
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

                  return Card(
                    margin: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 4,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            student.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: behaviors
                                .map(
                                  (behavior) => FilledButton.tonal(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: behavior.type ==
                                              'positive'
                                          ? Colors.green[100]
                                          : Colors.red[100],
                                      foregroundColor: behavior.type ==
                                              'positive'
                                          ? Colors.green[900]
                                          : Colors.red[900],
                                    ),
                                    onPressed: () => _logBehavior(
                                      context,
                                      student,
                                      behavior,
                                    ),
                                    child: Text(
                                      '${behavior.title} (${behavior.points > 0 ? '+${behavior.points}' : behavior.points})',
                                    ),
                                  ),
                                )
                                .toList(),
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
      ),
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
            color:
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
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
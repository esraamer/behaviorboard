import 'package:flutter/material.dart';
import '../../models/class_model.dart';
import '../../models/session_model.dart';
import '../../models/student_model.dart';
import '../../models/event_model.dart';
import '../../services/student_service.dart';
import '../../services/event_service.dart';
import 'student_tracking_card.dart';

class BehaviorTrackerScreen extends StatelessWidget {
  final ClassModel classModel;
  final SessionModel session;

  const BehaviorTrackerScreen({
    super.key,
    required this.classModel,
    required this.session,
  });

  Future<void> _addEvent({
    required BuildContext context,
    required String studentId,
    required String type,
  }) async {
    try {
      await EventService().addEvent(
        classId: classModel.id,
        sessionId: session.id,
        studentId: studentId,
        type: type,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding event: $e')),
        );
      }
    }
  }

  Future<void> _undoLastEvent({
    required BuildContext context,
    required String studentId,
  }) async {
    try {
      await EventService().undoLastEventForStudent(
        classId: classModel.id,
        sessionId: session.id,
        studentId: studentId,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Last event undone'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error undoing event: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final studentService = StudentService();
    final eventService = EventService();
    final trackerSubtitleStyle =
        Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            );
    final trackerTitle = '${classModel.className} - Tracking';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(trackerTitle),
            Text(
              session.title,
              style: trackerSubtitleStyle,
            ),
          ],
        ),
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<StudentModel>>(
        stream: studentService.getStudentsForClass(classModel.id),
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
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 80,
                    color:
                        Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'No students in this class',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add students before starting tracking',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ],
              ),
            );
          }

          return StreamBuilder<List<EventModel>>(
            stream: eventService.getEventsForSession(
              classId: classModel.id,
              sessionId: session.id,
            ),
            builder: (context, eventSnapshot) {
              if (eventSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final allEvents = eventSnapshot.data ?? [];

              return ListView.builder(
                padding: const EdgeInsets.all(8.0),
                itemCount: students.length,
                itemBuilder: (context, index) {
                  final student = students[index];
                  final studentEvents = allEvents
                      .where((e) => e.studentId == student.id)
                      .toList();

                  return StudentTrackingCard(
                    student: student,
                    events: studentEvents,
                    onPositive: () => _addEvent(
                      context: context,
                      studentId: student.id,
                      type: 'positive',
                    ),
                    onNegative: () => _addEvent(
                      context: context,
                      studentId: student.id,
                      type: 'negative',
                    ),
                    onUndo: () => _undoLastEvent(
                      context: context,
                      studentId: student.id,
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
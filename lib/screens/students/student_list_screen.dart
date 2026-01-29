import 'package:flutter/material.dart';
import '../../models/class_model.dart';
import '../../models/student_model.dart';
import '../../services/student_service.dart';
import '../../services/session_service.dart';
import '../sessions/session_list_screen.dart';
import '../dashboard/teacher_dashboard_screen.dart';
import '../rules/rules_config_screen.dart';
import 'add_student_dialog.dart';

class StudentListScreen extends StatelessWidget {
  final ClassModel classModel;

  const StudentListScreen({
    super.key,
    required this.classModel,
  });

  void _showAddStudentDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddStudentDialog(classId: classModel.id),
    );
  }

  void _openSessions(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SessionListScreen(classModel: classModel),
      ),
    );
  }

  void _openRules(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RulesConfigScreen(classModel: classModel),
      ),
    );
  }

  Future<void> _openDashboard(BuildContext context) async {
    final sessionService = SessionService();
    final activeSession =
        await sessionService.getActiveSessionForToday(classModel.id);

    if (!context.mounted) return;

    if (activeSession == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No active session today. Start a session first.'),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TeacherDashboardScreen(
          classModel: classModel,
          session: activeSession,
        ),
      ),
    );
  }

  Future<void> _deleteStudent(
    BuildContext context,
    StudentModel student,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Student'),
        content: Text('Are you sure you want to delete ${student.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete == true && context.mounted) {
      try {
        await StudentService().deleteStudent(
          classId: classModel.id,
          studentId: student.id,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Student deleted')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting student: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final studentService = StudentService();
    final gradeLabel =
        'Grade ${classModel.grade}${classModel.section.isNotEmpty ? ' - ${classModel.section}' : ''}';
    final subtitleStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(classModel.className),
            Text(
              gradeLabel,
              style: subtitleStyle,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.dashboard),
            tooltip: 'Dashboard',
            onPressed: () => _openDashboard(context),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Rules',
            onPressed: () => _openRules(context),
          ),
          IconButton(
            icon: const Icon(Icons.event_note),
            tooltip: 'Sessions',
            onPressed: () => _openSessions(context),
          ),
        ],
      ),
      body: StreamBuilder<List<StudentModel>>(
        stream: studentService.getStudentsForClass(classModel.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading students',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final students = snapshot.data ?? [];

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
                    'No students yet',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap the + button to add your first student',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: students.length,
            itemBuilder: (context, index) {
              final student = students[index];
              return Card(
                margin: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(
                      student.name.isNotEmpty
                          ? student.name[0].toUpperCase()
                          : 'S',
                    ),
                  ),
                  title: Text(
                    student.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _deleteStudent(context, student),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddStudentDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Student'),
      ),
    );
  }
}
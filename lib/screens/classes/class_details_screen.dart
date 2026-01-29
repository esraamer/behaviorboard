import 'package:flutter/material.dart';

import '../../models/class_model.dart';
import '../behaviors/behavior_setup_screen.dart';
import '../students/student_list_screen.dart';
import '../tracking/class_behavior_tracker_screen.dart';

class ClassDetailsScreen extends StatelessWidget {
  final ClassModel classModel;

  const ClassDetailsScreen({
    super.key,
    required this.classModel,
  });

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

  void _openTracker(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            ClassBehaviorTrackerScreen(classModel: classModel),
      ),
    );
  }

  void _showHistoryComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('History view coming soon')),
    );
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
            Text(classModel.className),
            Text(
              'Grade ${classModel.grade}${classModel.section.isNotEmpty ? ' - ${classModel.section}' : ''}',
              style: subtitleStyle,
            ),
          ],
        ),
      ),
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
            icon: Icons.history,
            title: 'History',
            subtitle: 'Review past logs (coming soon)',
            onTap: () => _showHistoryComingSoon(context),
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
        leading: CircleAvatar(
          child: Icon(icon),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
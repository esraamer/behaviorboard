import 'package:flutter/material.dart';
import '../../models/class_model.dart';
import '../../models/session_model.dart';
import '../../models/student_model.dart';
import '../../models/event_model.dart';
import '../../models/student_status_model.dart';
import '../../models/rule_config_model.dart';
import '../../services/student_service.dart';
import '../../services/event_service.dart';
import '../../services/rules_service.dart';
import '../schedule/weekly_schedule_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';




class TeacherDashboardScreen extends StatelessWidget {
  final ClassModel classModel;
  final SessionModel session;

  const TeacherDashboardScreen({
    super.key,
    required this.classModel,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    final studentService = StudentService();
    final eventService = EventService();
    final rulesService = RulesService();
    final subtitleStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Dashboard - ${session.title}'),
            Text(
              classModel.className,
              style: subtitleStyle,
            ),
          ],
        ),
      ),
      drawer: Drawer(
child: ListView(
  padding: EdgeInsets.zero,
  children: [
    const DrawerHeader(
      decoration: BoxDecoration(),
      child: Align(
        alignment: Alignment.bottomLeft,
        child: Text(
          'BehaviorBoard',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
    ),

    ListTile(
      leading: const Icon(Icons.dashboard_outlined),
      title: const Text('Dashboard'),
      onTap: () => Navigator.of(context).pop(),
    ),

    ListTile(
      leading: const Icon(Icons.calendar_month_outlined),
      title: const Text('Schedule'),
      onTap: () {
        Navigator.of(context).pop();
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const WeeklyScheduleScreen()),
        );
      },
    ),

    const Divider(),

    ListTile(
      leading: const Icon(Icons.person_outline),
      title: const Text('Profile'),
      onTap: () {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile coming soon')),
        );
      },
    ),

    ListTile(
      leading: const Icon(Icons.class_outlined),
      title: const Text('Classes'),
      onTap: () {
        Navigator.of(context).pop();
        // We'll wire this to ClassesScreen next.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Go to Classes screen next')),
        );
      },
    ),

    ListTile(
      leading: const Icon(Icons.settings_outlined),
      title: const Text('Settings'),
      onTap: () {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings coming soon')),
        );
      },
    ),

    const Divider(),

    ListTile(
      leading: const Icon(Icons.logout),
      title: const Text('Logout'),
      onTap: () async {
        Navigator.of(context).pop();
        await FirebaseAuth.instance.signOut();
      },
    ),
  ],
),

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

          return StreamBuilder<List<EventModel>>(
            stream: eventService.getEventsForSession(
              classId: classModel.id,
              sessionId: session.id,
            ),
            builder: (context, eventSnapshot) {
              if (eventSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final events = eventSnapshot.data ?? [];

              return StreamBuilder<RuleConfigModel>(
                stream: rulesService.getRulesStream(classModel.id),
                builder: (context, rulesSnapshot) {
                  if (rulesSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final rules =
                      rulesSnapshot.data ?? RuleConfigModel.defaultConfig();

                  final statuses = rulesService.evaluateAllStudents(
                    students: students,
                    events: events,
                    rules: rules,
                  );

                  final topPerformers =
                      rulesService.getTopPerformers(statuses, 5);
                  final atRisk = rulesService.getAtRiskStudents(statuses);
                  final withActions =
                      rulesService.getStudentsWithActions(statuses);

                  return ListView(
                    padding: const EdgeInsets.all(16.0),
                    children: [
                      _buildSummaryCards(context, statuses),
                      const SizedBox(height: 24),
                      _buildTopPerformersSection(context, topPerformers),
                      const SizedBox(height: 24),
                      _buildAtRiskSection(context, atRisk),
                      const SizedBox(height: 24),
                      _buildActionListSection(context, withActions),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSummaryCards(
      BuildContext context, List<StudentStatusModel> statuses) {
    final totalPositive =
        statuses.fold<int>(0, (sum, s) => sum + s.positiveCount);
    final totalNegative =
        statuses.fold<int>(0, (sum, s) => sum + s.negativeCount);
    final studentsWithRewards = statuses.where((s) => s.hasReward).length;
    final studentsAtRisk = statuses.where((s) => s.isAtRisk).length;

    return Row(
      children: [
        Expanded(
          child: Card(
            color: Colors.green[50],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Icon(Icons.thumb_up, color: Colors.green[700], size: 32),
                  const SizedBox(height: 8),
                  Text(
                    '$totalPositive',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.green[700],
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Text('Total Positive'),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            color: Colors.red[50],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Icon(Icons.thumb_down, color: Colors.red[700], size: 32),
                  const SizedBox(height: 8),
                  Text(
                    '$totalNegative',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.red[700],
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Text('Total Negative'),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            color: Colors.blue[50],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Icon(Icons.emoji_events, color: Colors.blue[700], size: 32),
                  const SizedBox(height: 8),
                  Text(
                    '$studentsWithRewards',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.blue[700],
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Text('With Rewards'),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            color: Colors.orange[50],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Icon(Icons.warning, color: Colors.orange[700], size: 32),
                  const SizedBox(height: 8),
                  Text(
                    '$studentsAtRisk',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.orange[700],
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Text('At Risk'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopPerformersSection(
      BuildContext context, List<StudentStatusModel> topPerformers) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.star, color: Colors.amber[700]),
            const SizedBox(width: 8),
            Text(
              'Top Performers',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (topPerformers.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('No positive events yet'),
            ),
          )
        else
          ...topPerformers.map((status) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green[100],
                    child: Text(
                      '${status.positiveCount}',
                      style: TextStyle(
                        color: Colors.green[900],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    status.student.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    status.currentReward ?? 'Keep going!',
                    style: TextStyle(color: Colors.green[700]),
                  ),
                  trailing: status.nextReward != null
                      ? Text(
                          '${status.nextRewardAt! - status.positiveCount} to:\n${status.nextReward}',
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.right,
                        )
                      : null,
                ),
              )),
      ],
    );
  }

  Widget _buildAtRiskSection(
      BuildContext context, List<StudentStatusModel> atRisk) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.warning, color: Colors.orange[700]),
            const SizedBox(width: 8),
            Text(
              'Students at Risk',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (atRisk.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('No students at risk'),
            ),
          )
        else
          ...atRisk.map((status) => Card(
                color: Colors.orange[50],
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.red[100],
                    child: Text(
                      '${status.negativeCount}',
                      style: TextStyle(
                        color: Colors.red[900],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    status.student.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    status.currentConsequence ?? 'Monitor behavior',
                    style: TextStyle(color: Colors.red[700]),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Net: ${status.netScore}',
                        style: TextStyle(
                          color: status.netScore >= 0
                              ? Colors.green[700]
                              : Colors.red[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildActionListSection(
      BuildContext context, List<StudentStatusModel> withActions) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.checklist, color: Colors.blue[700]),
            const SizedBox(width: 8),
            Text(
              'Action List',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (withActions.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('No actions to take'),
            ),
          )
        else
          ...withActions.map((status) {
            final action = status.currentReward ?? status.currentConsequence;
            final isReward = status.currentReward != null;

            return Card(
              child: ListTile(
                leading: Icon(
                  isReward ? Icons.emoji_events : Icons.warning_amber,
                  color: isReward ? Colors.green[700] : Colors.orange[700],
                ),
                title: Text(
                  status.student.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(action ?? ''),
                trailing: Chip(
                  label: Text(
                    '${status.positiveCount}/${status.negativeCount}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  backgroundColor:
                      isReward ? Colors.green[100] : Colors.orange[100],
                ),
              ),
            );
          }),
      ],
    );
  }
}
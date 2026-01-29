import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/class_model.dart';
import '../../models/session_model.dart';
import '../../services/session_service.dart';
import '../../services/student_service.dart';
import '../../services/event_service.dart';
import '../../services/public_view_service.dart';
import '../tracking/behavior_tracker_screen.dart';
import 'start_session_dialog.dart';

class SessionListScreen extends StatelessWidget {
  final ClassModel classModel;

  const SessionListScreen({
    super.key,
    required this.classModel,
  });

  void _showStartSessionDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StartSessionDialog(classId: classModel.id),
    );

    if (result == true) {
      // Session started successfully
    }
  }

  void _openTracker(BuildContext context, SessionModel session) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => BehaviorTrackerScreen(
          classModel: classModel,
          session: session,
        ),
      ),
    );
  }

  Future<void> _toggleSharing(
    BuildContext context,
    SessionModel session,
  ) async {
    final publicViewService = PublicViewService();
    final isShared = await publicViewService.isSessionShared(
      classModel.id,
      session.id,
    );

    if (!context.mounted) return;

    if (isShared) {
      final shouldDisable = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Stop Sharing'),
          content: const Text(
            'Are you sure you want to stop sharing this session? Students will no longer be able to view it.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Stop Sharing'),
            ),
          ],
        ),
      );

      if (shouldDisable == true && context.mounted) {
        try {
          await publicViewService.disableSharing(
            classId: classModel.id,
            sessionId: session.id,
          );
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Sharing disabled')),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error: $e')),
            );
          }
        }
      }
    } else {
      final students =
          await StudentService().getStudentsForClass(classModel.id).first;
      final events = await EventService()
          .getEventsForSession(
            classId: classModel.id,
            sessionId: session.id,
          )
          .first;

      if (!context.mounted) return;

      try {
        final shareCode = await publicViewService.enableSharing(
          classId: classModel.id,
          sessionId: session.id,
          className: classModel.className,
          dateISO: session.dateISO,
          students: students,
          events: events,
        );

        if (context.mounted) {
          _showShareCodeDialog(context, shareCode);
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error enabling sharing: $e')),
          );
        }
      }
    }
  }

  void _showShareCodeDialog(BuildContext context, String shareCode) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share Code Generated'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Share this code with students:'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.indigo[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.indigo[700]!, width: 2),
              ),
              child: Text(
                shareCode,
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 8,
                  color: Colors.indigo[700],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Students can enter this code on their devices to view the session.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: shareCode));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Code copied to clipboard')),
              );
            },
            child: const Text('Copy Code'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _endSession(
    BuildContext context,
    SessionModel session,
  ) async {
    final shouldEnd = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Session'),
        content: Text('Are you sure you want to end "${session.title}"?'),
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

    if (shouldEnd == true && context.mounted) {
      try {
        await SessionService().endSession(
          classId: classModel.id,
          sessionId: session.id,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Session ended')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error ending session: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteSession(
    BuildContext context,
    SessionModel session,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Session'),
        content: Text(
          'Are you sure you want to delete "${session.title}"?\nThis will also delete all events in this session.',
        ),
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
        await SessionService().deleteSession(
          classId: classModel.id,
          sessionId: session.id,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Session deleted')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting session: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionService = SessionService();

    return Scaffold(
      appBar: AppBar(
        title: Text('${classModel.className} - Sessions'),
      ),
      body: StreamBuilder<List<SessionModel>>(
        stream: sessionService.getSessionsForClass(classModel.id),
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
                    'Error loading sessions',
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

          final sessions = snapshot.data ?? [];

          if (sessions.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.event_outlined,
                    size: 80,
                    color:
                        Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'No sessions yet',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap the + button to start your first session',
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
            itemCount: sessions.length,
            itemBuilder: (context, index) {
              final session = sessions[index];
              return FutureBuilder<bool>(
                future: PublicViewService()
                    .isSessionShared(classModel.id, session.id),
                builder: (context, sharedSnapshot) {
                  final isShared = sharedSnapshot.data ?? false;

                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 4.0,
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: session.isActive
                            ? Colors.green
                            : Theme.of(context).colorScheme.primaryContainer,
                        child: Icon(
                          session.isActive ? Icons.play_arrow : Icons.event,
                          color: session.isActive
                              ? Colors.white
                              : Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              session.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (isShared)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue[100],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.cast,
                                      size: 12, color: Colors.blue[700]),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Shared',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.blue[700],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      subtitle: Text(
                        '${session.displayDate}${session.isActive ? ' • Active' : ''}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (session.isActive)
                            FilledButton.icon(
                              onPressed: () => _openTracker(context, session),
                              icon: const Icon(Icons.touch_app, size: 18),
                              label: const Text('Track'),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.green[700],
                              ),
                            ),
                          const SizedBox(width: 8),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'share') {
                                _toggleSharing(context, session);
                              } else if (value == 'end' && session.isActive) {
                                _endSession(context, session);
                              } else if (value == 'delete') {
                                _deleteSession(context, session);
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'share',
                                child: Row(
                                  children: [
                                    Icon(
                                      isShared ? Icons.stop_circle : Icons.cast,
                                      color: isShared
                                          ? Colors.red
                                          : Colors.blue,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(isShared
                                        ? 'Stop Sharing'
                                        : 'Share to Projector'),
                                  ],
                                ),
                              ),
                              if (session.isActive)
                                const PopupMenuItem(
                                  value: 'end',
                                  child: Row(
                                    children: [
                                      Icon(Icons.stop),
                                      SizedBox(width: 8),
                                      Text('End Session'),
                                    ],
                                  ),
                                ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete_outline,
                                        color: Colors.red),
                                    SizedBox(width: 8),
                                    Text('Delete',
                                        style: TextStyle(color: Colors.red)),
                                  ],
                                ),
                              ),
                            ],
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showStartSessionDialog(context),
        icon: const Icon(Icons.play_arrow),
        label: const Text('Start Session'),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import '../../models/student_model.dart';
import '../../models/event_model.dart';

class StudentTrackingCard extends StatelessWidget {
  final StudentModel student;
  final List<EventModel> events;
  final VoidCallback onPositive;
  final VoidCallback onNegative;
  final VoidCallback onUndo;

  const StudentTrackingCard({
    super.key,
    required this.student,
    required this.events,
    required this.onPositive,
    required this.onNegative,
    required this.onUndo,
  });

  Map<String, int> get counts {
    int positive = 0;
    int negative = 0;

    for (final event in events) {
      if (event.type == 'positive') {
        positive++;
      } else if (event.type == 'negative') {
        negative++;
      }
    }

    return {
      'positive': positive,
      'negative': negative,
    };
  }

  @override
  Widget build(BuildContext context) {
    final positiveCount = counts['positive'] ?? 0;
    final negativeCount = counts['negative'] ?? 0;
    final hasEvents = events.isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.thumb_up,
                        size: 14,
                        color: Colors.green[700],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$positiveCount',
                        style: TextStyle(
                          color: Colors.green[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.thumb_down,
                        size: 14,
                        color: Colors.red[700],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$negativeCount',
                        style: TextStyle(
                          color: Colors.red[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: ElevatedButton(
                  onPressed: onPositive,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 20),
                      SizedBox(width: 4),
                      Text('✓'),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: ElevatedButton(
                  onPressed: onNegative,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cancel, size: 20),
                      SizedBox(width: 4),
                      Text('✗'),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: hasEvents ? onUndo : null,
              icon: const Icon(Icons.undo),
              tooltip: 'Undo last',
              color: hasEvents ? Colors.orange : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}
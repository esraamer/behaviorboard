import 'package:flutter/material.dart';


class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule'),
      ),
      body: const Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekly Schedule',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text(
              'This will be your global timetable (not inside each class).',
            ),
            SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: Icon(Icons.calendar_month),
                title: Text('Next step: Build the timetable editor'),
                subtitle: Text(
                  'Add slots (day + time) and link each slot to a class.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../models/class_model.dart';
import '../../models/schedule_slot_model.dart';
import '../../services/class_service.dart';
import '../../services/schedule_service.dart';

class WeeklyScheduleScreen extends StatelessWidget {
  const WeeklyScheduleScreen({super.key});

  static const _dayNames = <int, String>{
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };

  @override
  Widget build(BuildContext context) {
    final scheduleService = ScheduleService();
    final classService = ClassService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule'),
      ),
      body: StreamBuilder<List<ScheduleSlotModel>>(
        stream: scheduleService.watchSchedule(),
        builder: (context, scheduleSnap) {
          if (scheduleSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (scheduleSnap.hasError) {
            return _ErrorState(message: scheduleSnap.error.toString());
          }

          final slots = scheduleSnap.data ?? [];

          // group by dayOfWeek
          final byDay = <int, List<ScheduleSlotModel>>{};
          for (final s in slots) {
            byDay.putIfAbsent(s.dayOfWeek, () => []).add(s);
          }
          for (final entry in byDay.entries) {
            entry.value.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('Weekly Schedule'),
                    subtitle: const Text(
                      'Add slots for your classes. The app can use this to auto-detect the active class.',
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (int day = 1; day <= 7; day++)
                      _DaySection(
                        dayLabel: _dayNames[day] ?? 'Day $day',
                        daySlots: byDay[day] ?? const [],
                        onToggleEnabled: (slotId, enabled) async {
                          await scheduleService.setSlotEnabled(
                            slotId: slotId,
                            isEnabled: enabled,
                          );
                        },
                        onDelete: (slotId) async {
                          await scheduleService.deleteSlot(slotId: slotId);
                        },
                      ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          // We need classes to choose from
          final classes = await classService.watchMyClasses().first;
          if (!context.mounted) return;

          if (classes.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Create a class first, then add schedule slots.')),
            );
            return;
          }

          showDialog(
            context: context,
            builder: (_) => _AddSlotDialog(classes: classes),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Slot'),
      ),
    );
  }
}

class _DaySection extends StatelessWidget {
  final String dayLabel;
  final List<ScheduleSlotModel> daySlots;
  final Future<void> Function(String slotId, bool enabled) onToggleEnabled;
  final Future<void> Function(String slotId) onDelete;

  const _DaySection({
    required this.dayLabel,
    required this.daySlots,
    required this.onToggleEnabled,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(dayLabel, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),

            if (daySlots.isEmpty)
              Text(
                'No slots',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),

            for (final s in daySlots)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Switch(
                  value: s.isEnabled,
                  onChanged: (v) => onToggleEnabled(s.id, v),
                ),
                title: Text(s.timeLabel),
                subtitle: Text('Class: ${s.classId}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => onDelete(s.id),
                  tooltip: 'Delete slot',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AddSlotDialog extends StatefulWidget {
  final List<ClassModel> classes;

  const _AddSlotDialog({required this.classes});

  @override
  State<_AddSlotDialog> createState() => _AddSlotDialogState();
}

class _AddSlotDialogState extends State<_AddSlotDialog> {
  final _scheduleService = ScheduleService();

  String? _classId;
  int _dayOfWeek = 1;

  int _startH = 8;
  int _startM = 0;
  int _endH = 8;
  int _endM = 50;

  int get _startMinutes => _startH * 60 + _startM;
  int get _endMinutes => _endH * 60 + _endM;

  @override
  void initState() {
    super.initState();
    _classId = widget.classes.first.id;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add schedule slot'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: _classId,
              items: widget.classes
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.id,
                      child: Text(c.className),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _classId = v),
              decoration: const InputDecoration(
                labelText: 'Class',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _dayOfWeek,
              items: const [
                DropdownMenuItem(value: 1, child: Text('Monday')),
                DropdownMenuItem(value: 2, child: Text('Tuesday')),
                DropdownMenuItem(value: 3, child: Text('Wednesday')),
                DropdownMenuItem(value: 4, child: Text('Thursday')),
                DropdownMenuItem(value: 5, child: Text('Friday')),
                DropdownMenuItem(value: 6, child: Text('Saturday')),
                DropdownMenuItem(value: 7, child: Text('Sunday')),
              ],
              onChanged: (v) => setState(() => _dayOfWeek = v ?? 1),
              decoration: const InputDecoration(
                labelText: 'Day',
              ),
            ),
            const SizedBox(height: 12),
            _TimeRow(
              label: 'Start',
              hour: _startH,
              minute: _startM,
              onHourChanged: (v) => setState(() => _startH = v),
              onMinuteChanged: (v) => setState(() => _startM = v),
            ),
            const SizedBox(height: 8),
            _TimeRow(
              label: 'End',
              hour: _endH,
              minute: _endM,
              onHourChanged: (v) => setState(() => _endH = v),
              onMinuteChanged: (v) => setState(() => _endM = v),
            ),
            const SizedBox(height: 8),
            Text(
              'Tip: keep End after Start.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final classId = _classId;
            if (classId == null) return;

            try {
              await _scheduleService.addSlot(
                classId: classId,
                dayOfWeek: _dayOfWeek,
                startMinutes: _startMinutes,
                endMinutes: _endMinutes,
                isEnabled: true,
              );

              if (!mounted) return;
              Navigator.of(context).pop();

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Slot added ✅')),
              );
            } catch (e) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(e.toString())),
              );
            }
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class _TimeRow extends StatelessWidget {
  final String label;
  final int hour;
  final int minute;
  final ValueChanged<int> onHourChanged;
  final ValueChanged<int> onMinuteChanged;

  const _TimeRow({
    required this.label,
    required this.hour,
    required this.minute,
    required this.onHourChanged,
    required this.onMinuteChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 52, child: Text(label)),
        Expanded(
          child: DropdownButtonFormField<int>(
            value: hour,
            items: List.generate(
              24,
              (i) => DropdownMenuItem(value: i, child: Text(i.toString().padLeft(2, '0'))),
            ),
            onChanged: (v) => onHourChanged(v ?? 0),
            decoration: const InputDecoration(labelText: 'Hour'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DropdownButtonFormField<int>(
            value: minute,
            items: const [
              DropdownMenuItem(value: 0, child: Text('00')),
              DropdownMenuItem(value: 5, child: Text('05')),
              DropdownMenuItem(value: 10, child: Text('10')),
              DropdownMenuItem(value: 15, child: Text('15')),
              DropdownMenuItem(value: 20, child: Text('20')),
              DropdownMenuItem(value: 25, child: Text('25')),
              DropdownMenuItem(value: 30, child: Text('30')),
              DropdownMenuItem(value: 35, child: Text('35')),
              DropdownMenuItem(value: 40, child: Text('40')),
              DropdownMenuItem(value: 45, child: Text('45')),
              DropdownMenuItem(value: 50, child: Text('50')),
              DropdownMenuItem(value: 55, child: Text('55')),
            ],
            onChanged: (v) => onMinuteChanged(v ?? 0),
            decoration: const InputDecoration(labelText: 'Min'),
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            const Text('Error'),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

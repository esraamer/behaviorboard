// File: lib/screens/dashboard/dashboard_home_screenI
import 'dart:async';

import 'package:flutter/material.dart';

import '../classes/class_details_screen.dart';
import '../schedule/schedule_screen.dart';
import '../tracking/class_behavior_tracker_screen.dart';

import '../../models/class_model.dart';
import '../../models/schedule_slot_model.dart';
import '../../services/class_service.dart';
import '../../services/schedule_service.dart';
import '../../services/behavior_session_service.dart';

class DashboardHomeScreen extends StatefulWidget {
  final String displayName;

  const DashboardHomeScreen({super.key, required this.displayName});

  @override
  State<DashboardHomeScreen> createState() => _DashboardHomeScreenState();
}

class _DashboardHomeScreenState extends State<DashboardHomeScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Recompute “active now” every 30 seconds.
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  int _minutesNow() {
    final now = DateTime.now();
    return now.hour * 60 + now.minute;
  }

  String _dayName(int dayOfWeek) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[(dayOfWeek - 1).clamp(0, 6)];
  }

  List<({ClassModel c, ScheduleSlotModel s})> _joinAndSort({
    required List<ClassModel> classes,
    required List<ScheduleSlotModel> slots,
  }) {
    final byId = {for (final c in classes) c.id: c};
    final joined = <({ClassModel c, ScheduleSlotModel s})>[];

    for (final s in slots) {
      if (!s.isEnabled) continue;

      final c = byId[s.classId];
      if (c == null) {
        continue; // slot points to a class that doesn't exist anymore
      }
      joined.add((c: c, s: s));
    }

    // Sort by day then start time
    joined.sort((a, b) {
      final d = a.s.dayOfWeek.compareTo(b.s.dayOfWeek);
      if (d != 0) return d;
      return a.s.startMinutes.compareTo(b.s.startMinutes);
    });

    return joined;
  }

  ({ClassModel c, ScheduleSlotModel s})? _findActive(
    List<({ClassModel c, ScheduleSlotModel s})> items,
  ) {
    final nowMin = _minutesNow();
    final today = DateTime.now().weekday; // 1..7

    for (final item in items) {
      if (item.s.dayOfWeek != today) continue;
      if (nowMin >= item.s.startMinutes && nowMin < item.s.endMinutes) {
        return item;
      }
    }
    return null;
  }

  ({ClassModel c, ScheduleSlotModel s})? _findNext(
    List<({ClassModel c, ScheduleSlotModel s})> items,
  ) {
    final nowMin = _minutesNow();
    final today = DateTime.now().weekday; // 1..7

    // Next later today
    for (final item in items) {
      if (item.s.dayOfWeek != today) continue;
      if (item.s.startMinutes > nowMin) return item;
    }

    // Then the first slot in upcoming days (wrap)
    for (int offset = 1; offset <= 7; offset++) {
      final d = ((today - 1 + offset) % 7) + 1; // 1..7
      for (final item in items) {
        if (item.s.dayOfWeek == d) return item;
      }
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final classService = ClassService();
    final scheduleService = ScheduleService();

    return StreamBuilder<List<ClassModel>>(
      stream: classService.watchMyClasses(),
      builder: (context, classSnap) {
        if (classSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (classSnap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Error loading classes:\n${classSnap.error}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        }

        final classes = classSnap.data ?? [];

        return StreamBuilder<List<ScheduleSlotModel>>(
          stream: scheduleService.watchSchedule(),
          builder: (context, slotSnap) {
            if (slotSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (slotSnap.hasError) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Error loading schedule:\n${slotSnap.error}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              );
            }

            final slots = slotSnap.data ?? [];
            final items = _joinAndSort(classes: classes, slots: slots);

            final active = _findActive(items);
            final next = _findNext(items);

            final today = DateTime.now().weekday; // 1..7
            final todayItems = items
                .where((x) => x.s.dayOfWeek == today)
                .toList();

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // HEADER
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        'Welcome, ${widget.displayName}!',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (active != null)
                      const Chip(
                        label: Text('LIVE'),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),

                const SizedBox(height: 6),
                Text(
                  'Your day at a glance',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),

                // ACTIVE NOW (primary card)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      final activeLocal = active; // capture
                      if (activeLocal == null) return;

                      showModalBottomSheet(
                        context: context,
                        showDragHandle: true,
                        builder: (_) {
                          return SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    activeLocal.c.displayName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    activeLocal.s.timeLabel,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                  const SizedBox(height: 14),
                                  FilledButton.icon(
                                    icon: const Icon(Icons.touch_app_outlined),
                                    label: const Text('Track behavior'),
                                    onPressed: () async {
                                      Navigator.of(context).pop();

                                      final sessionRef =
                                          await BehaviorSessionService()
                                              .startOrGetSession(
                                                classId: activeLocal.c.id,
                                                slotId: activeLocal.s.id,
                                              );

                                      if (!context.mounted) return;

                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ClassBehaviorTrackerScreen(
                                                classModel: activeLocal.c,
                                                sessionId: sessionRef.id,
                                              ),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.info_outline),
                                    label: const Text('View class details'),
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ClassDetailsScreen(
                                            classModel: activeLocal.c,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              // was withOpacity(0.12) -> withAlpha(31)
                              color: Theme.of(
                                context,
                              ).colorScheme.primary.withAlpha(31),
                            ),
                            child: Icon(
                              active == null
                                  ? Icons.pause_circle_outline
                                  : Icons.play_circle,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Active now',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  active == null
                                      ? 'No class currently active'
                                      : '${active.c.displayName} • ${active.s.timeLabel}',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          if (active != null)
                            const Chip(
                              label: Text('LIVE'),
                              visualDensity: VisualDensity.compact,
                            ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // UP NEXT (premium card)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      final nextLocal = next; // capture
                      if (nextLocal == null) return;

                      showModalBottomSheet(
                        context: context,
                        showDragHandle: true,
                        builder: (_) {
                          return SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    nextLocal.c.displayName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_dayName(nextLocal.s.dayOfWeek)} • ${nextLocal.s.timeLabel}',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                  const SizedBox(height: 14),
                                  FilledButton.icon(
                                    icon: const Icon(Icons.info_outline),
                                    label: const Text('View class details'),
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ClassDetailsScreen(
                                            classModel: nextLocal.c,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.touch_app_outlined),
                                    label: const Text(
                                      'Track behavior (when class starts)',
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'This class is not active yet.',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Theme.of(
                                context,
                              ).colorScheme.primary.withAlpha(31),
                            ),
                            child: Icon(
                              Icons.skip_next,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Up next',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  next == null
                                      ? 'No upcoming classes found'
                                      : '${next.c.displayName} • ${_dayName(next.s.dayOfWeek)} • ${next.s.timeLabel}',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // QUICK ACTIONS
                
                Text(
                  'Quick actions',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),

                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.touch_app_outlined, size: 18),
                      label: const Text('Track now'),
                      onPressed: () async {
                        final activeLocal = active;
                        if (activeLocal == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('No active class right now.'),
                            ),
                          );
                          return;
                        }

                        final sessionRef = await BehaviorSessionService()
                            .startOrGetSession(
                              classId: activeLocal.c.id,
                              slotId: activeLocal.s.id,
                            );

                        if (!context.mounted) return;

                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ClassBehaviorTrackerScreen(
                              classModel: activeLocal.c,
                              sessionId: sessionRef.id,

                            ),
                          ),
                        );
                      },
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.info_outline, size: 18),
                      label: const Text('Class details'),
                      onPressed: () {
                        final activeLocal = active;
                        if (activeLocal == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('No active class right now.'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ClassDetailsScreen(classModel: activeLocal.c),
                          ),
                        );
                      },
                    ),
                    ActionChip(
  avatar: const Icon(Icons.bug_report_outlined, size: 18),
  label: const Text('Test tracker'),
  onPressed: () async {
    if (classes.isEmpty || items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a class + schedule slot first.')),
      );
      return;
    }

    // Pick any slot (first one)
    final first = items.first;

    final sessionRef = await BehaviorSessionService().startOrGetSession(
      classId: first.c.id,
      slotId: first.s.id,
    );

    if (!context.mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ClassBehaviorTrackerScreen(
          classModel: first.c,
          sessionId: sessionRef.id,
        ),
      ),
    );
  },
),

                    ActionChip(
                      avatar: const Icon(
                        Icons.calendar_month_outlined,
                        size: 18,
                      ),
                      label: const Text('Edit schedule'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ScheduleScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // TODAY'S SCHEDULE (quick glance)
                Text(
                  'Today’s schedule',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),

                Card(
                  child: todayItems.isEmpty
                      ? ListTile(
                          leading: const Icon(Icons.today_outlined),
                          title: const Text('No classes today'),
                          subtitle: const Text(
                            'Add slots from Schedule to see them here.',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ScheduleScreen(),
                              ),
                            );
                          },
                        )
                      : Column(
                          children: [
                            for (final item in todayItems)
                              ListTile(
                                leading: const Icon(Icons.schedule),
                                title: Text(item.c.displayName),
                                subtitle: Text(item.s.timeLabel),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () {
                                  showModalBottomSheet(
                                    context: context,
                                    showDragHandle: true,
                                    builder: (_) {
                                      return SafeArea(
                                        child: Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            16,
                                            4,
                                            16,
                                            16,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Text(
                                                item.c.displayName,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                item.s.timeLabel,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                              const SizedBox(height: 14),
                                              FilledButton.icon(
                                                icon: const Icon(
                                                  Icons.touch_app_outlined,
                                                ),
                                                label: const Text(
                                                  'Track behavior',
                                                ),
                                                onPressed: () async {
                                                  Navigator.of(context).pop();

                                                  final sessionRef =
                                                      await BehaviorSessionService()
                                                          .startOrGetSession(
                                                            classId: item.c.id,
                                                            slotId: item.s.id,
                                                          );

                                                  if (!context.mounted) return;

                                                  Navigator.of(context).push(
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          ClassBehaviorTrackerScreen(
                                                            classModel: item.c,
                                                            sessionId:
                                                                sessionRef.id,
                                                          ),
                                                    ),
                                                  );
                                                },
                                              ),
                                              const SizedBox(height: 10),
                                              OutlinedButton.icon(
                                                icon: const Icon(
                                                  Icons.info_outline,
                                                ),
                                                label: const Text(
                                                  'View class details',
                                                ),
                                                onPressed: () {
                                                  Navigator.of(context).pop();
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          ClassDetailsScreen(
                                                            classModel: item.c,
                                                          ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                          ],
                        ),
                ),

                const SizedBox(height: 12),

                Text(
                  'Tip: Use Schedule to set your weekly timetable. The app will auto-detect the active class.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

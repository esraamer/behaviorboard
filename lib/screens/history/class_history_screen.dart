// File: lib/screens/history/class_history_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/class_model.dart';

class ClassHistoryScreen extends StatelessWidget {
  final ClassModel classModel;
  const ClassHistoryScreen({super.key, required this.classModel});

  Stream<QuerySnapshot<Map<String, dynamic>>> _endedSessionsStream() {
    return FirebaseFirestore.instance
        .collection('classes')
        .doc(classModel.id)
        .collection('sessions')
        .where('isActive', isEqualTo: false)
        .orderBy('endedAt', descending: true)
        .limit(200)
        .snapshots();
  }

  String _fmtTs(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
    }
    return '—';
  }

  String _dayLabel(dynamic dayKey, dynamic startedAt) {
    // prefer dayKey (yyyy-m-d) if present, else fall back to startedAt
    final dk = (dayKey ?? '').toString().trim();
    if (dk.isNotEmpty) return dk;
    return _fmtTs(startedAt).split(' ').first; // dd/MM/yyyy
  }

  int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('${classModel.className} • History'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _endedSessionsStream(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(
              child: Text(
                'Error loading sessions\n${snap.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No ended sessions yet.\nEnd a tracking session to see it here.',
                textAlign: TextAlign.center,
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final sDoc = docs[i];
              final data = sDoc.data();

              final slotId = (data['slotId'] ?? '').toString();
              final dayKey = data['dayKey'];
              final startedAt = data['startedAt'];
              final endedAt = data['endedAt'];

              // Cached totals (new sessions will have these)
              final net = _asInt(data['netPoints']);
              final pos = _asInt(data['posCount']);
              final neg = _asInt(data['negCount']);
              final events = _asInt(data['eventsCount']);

              final topLine = [
                _dayLabel(dayKey, startedAt),
                if (slotId.isNotEmpty) 'Slot: $slotId',
              ].join(' • ');

              final timeLine = [
                'Start: ${_fmtTs(startedAt)}',
                'End: ${_fmtTs(endedAt)}',
              ].join(' • ');

              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SessionEventsScreen(
                          classModel: classModel,
                          sessionId: sDoc.id,
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.history, color: cs.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                topLine,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          timeLine,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 10),

                        // Summary chips
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _MiniChip(label: 'Net $net'),
                            _MiniChip(label: '+$pos'),
                            _MiniChip(label: '-$neg'),
                            _MiniChip(label: '$events events'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class SessionEventsScreen extends StatelessWidget {
  final ClassModel classModel;
  final String sessionId;

  const SessionEventsScreen({
    super.key,
    required this.classModel,
    required this.sessionId,
  });

  Stream<QuerySnapshot<Map<String, dynamic>>> _eventsStream() {
    return FirebaseFirestore.instance
        .collection('classes')
        .doc(classModel.id)
        .collection('sessions')
        .doc(sessionId)
        .collection('events')
        .orderBy('occurredAt', descending: true)
        .limit(500)
        .snapshots();
  }

  String _fmtTs(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(d.day)}/${two(d.month)}/${two(d.hour)}:${two(d.minute)}';
    }
    return '—';
  }

  int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('${classModel.className} • Session'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _eventsStream(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(
              child: Text(
                'Error loading events\n${snap.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No events in this session.',
                textAlign: TextAlign.center,
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final e = docs[i].data();

              final studentName = (e['studentName'] ?? 'Student').toString();
              final behaviorTitle = (e['behaviorTitle'] ?? 'Behavior').toString();
              final type = (e['behaviorType'] ?? '').toString();
              final points = _asInt(e['points']);

              final when = e['occurredAt'] ?? e['createdAt'];
              final note = (e['note'] ?? '').toString().trim();

              final subtitle = [
                if (type.isNotEmpty) type,
                'Points: $points',
                'Time: ${_fmtTs(when)}',
                if (note.isNotEmpty) 'Note: $note',
              ].join(' • ');

              final isPositive = type == 'positive';

              return Card(
                child: ListTile(
                  leading: Icon(
                    Icons.event_note_outlined,
                    color: isPositive ? cs.primary : cs.error,
                  ),
                  title: Text('$studentName — $behaviorTitle'),
                  subtitle: Text(subtitle),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  const _MiniChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}

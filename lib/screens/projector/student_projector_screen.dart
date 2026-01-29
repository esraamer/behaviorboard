import 'package:flutter/material.dart';
import '../../models/public_view_summary_model.dart';
import '../../services/public_view_service.dart';

class StudentProjectorScreen extends StatelessWidget {
  final String shareCode;

  const StudentProjectorScreen({
    super.key,
    required this.shareCode,
  });

  @override
  Widget build(BuildContext context) {
    final publicViewService = PublicViewService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Class Progress'),
        backgroundColor: Colors.indigo[700],
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<PublicViewSummaryModel?>(
        stream: publicViewService.getSummaryStreamByShareCode(shareCode),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading session',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            );
          }

          final summary = snapshot.data;

          if (summary == null || !summary.isShared) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.block, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'Invalid or expired share code',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Please check with your teacher',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              _buildHeader(context, summary),
              Expanded(
                child: summary.students.isEmpty
                    ? _buildEmptyState(context)
                    : _buildStudentList(context, summary),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, PublicViewSummaryModel summary) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.indigo[700]!, Colors.indigo[500]!],
        ),
      ),
      child: Column(
        children: [
          Text(
            summary.className,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            summary.dateISO,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white70,
                ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildStatCard(
                context,
                icon: Icons.thumb_up,
                label: 'Class Positives',
                value: '${summary.totalPositive}',
                color: Colors.green[400]!,
              ),
            ],
          ),
          if (summary.rewardGoal.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.emoji_events, color: Colors.amber, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    summary.rewardGoal,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[700],
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 80,
            color: Theme.of(context).colorScheme.primary..withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No students yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentList(
      BuildContext context, PublicViewSummaryModel summary) {
    final sortedStudents = List.from(summary.students)
      ..sort((a, b) => b.positiveCount.compareTo(a.positiveCount));

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: sortedStudents.length,
      itemBuilder: (context, index) {
        final student = sortedStudents[index];
        final rank = index + 1;

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4.0),
          elevation: 2,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: rank <= 3
                  ? (rank == 1
                      ? Colors.amber[700]
                      : rank == 2
                          ? Colors.grey[400]
                          : Colors.orange[700])
                  : Colors.blue[700],
              child: Text(
                rank <= 3 ? ['🥇', '🥈', '🥉'][rank - 1] : '$rank',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              student.displayName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Row(
              children: [
                Icon(
                  Icons.thumb_up,
                  size: 16,
                  color: Colors.green[700],
                ),
                const SizedBox(width: 4),
                Text(
                  '${student.positiveCount} positives',
                  style: TextStyle(color: Colors.green[700]),
                ),
              ],
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: student.getStatusColor().withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: student.getStatusColor(),
                  width: 2,
                ),
              ),
              child: Text(
                student.statusLabel,
                style: TextStyle(
                  color: student.getStatusColor(),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
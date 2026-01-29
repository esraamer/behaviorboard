import 'package:flutter/material.dart';

import '../../models/behavior_model.dart';
import '../../models/class_model.dart';
import '../../services/behavior_service.dart';

class BehaviorSetupScreen extends StatefulWidget {
  final ClassModel classModel;

  const BehaviorSetupScreen({
    super.key,
    required this.classModel,
  });

  @override
  State<BehaviorSetupScreen> createState() => _BehaviorSetupScreenState();
}

class _BehaviorSetupScreenState extends State<BehaviorSetupScreen> {
  final _behaviorService = BehaviorService();

  Future<void> _showAddBehaviorDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final pointsController = TextEditingController(text: '1');
    String type = 'positive';

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Behavior'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Behavior title',
                  border: OutlineInputBorder(),
                ),
                autofocus: true,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.length < 2) {
                    return 'Title must be at least 2 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: type,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'positive',
                    child: Text('Positive'),
                  ),
                  DropdownMenuItem(
                    value: 'negative',
                    child: Text('Negative'),
                  ),
                ],
                onChanged: (value) => type = value ?? 'positive',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: pointsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Points',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final parsed = int.tryParse(value ?? '');
                  if (parsed == null) {
                    return 'Enter a valid number';
                  }
                  if (parsed == 0) {
                    return 'Points cannot be zero';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(context).pop(true);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (shouldSave == true) {
      try {
        await _behaviorService.addBehavior(
          classId: widget.classModel.id,
          title: titleController.text,
          type: type,
          points: int.parse(pointsController.text),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Behavior added')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error adding behavior: $e')),
          );
        }
      }
    }

    titleController.dispose();
    pointsController.dispose();
  }

  Future<void> _toggleBehavior(
    BehaviorModel behavior,
    bool isActive,
  ) async {
    try {
      await _behaviorService.setBehaviorActive(
        classId: widget.classModel.id,
        behaviorId: behavior.id,
        isActive: isActive,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating behavior: $e')),
        );
      }
    }
  }

  Future<void> _deleteBehavior(BehaviorModel behavior) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Behavior'),
        content: Text(
          'Delete "${behavior.title}"? This cannot be undone.',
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

    if (shouldDelete == true) {
      try {
        await _behaviorService.deleteBehavior(
          classId: widget.classModel.id,
          behaviorId: behavior.id,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Behavior deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting behavior: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Behaviors - ${widget.classModel.className}'),
      ),
      body: StreamBuilder<List<BehaviorModel>>(
        stream: _behaviorService.watchBehaviors(widget.classModel.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading behaviors: ${snapshot.error}'),
            );
          }

          final behaviors = snapshot.data ?? [];

          if (behaviors.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.emoji_events_outlined,
                    size: 80,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No behaviors yet',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap + to add your first behavior',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12.0),
            itemCount: behaviors.length,
            itemBuilder: (context, index) {
              final behavior = behaviors[index];
              final typeLabel =
                  behavior.type == 'positive' ? 'Positive' : 'Negative';
              final typeColor =
                  behavior.type == 'positive' ? Colors.green : Colors.red;

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: typeColor.withValues(alpha: 0.15),
                    child: Icon(
                      behavior.type == 'positive'
                          ? Icons.add_reaction
                          : Icons.warning_amber,
                      color: typeColor,
                    ),
                  ),
                  title: Text(
                    behavior.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '$typeLabel • ${behavior.points > 0 ? '+${behavior.points}' : behavior.points} pts',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: behavior.isActive,
                        onChanged: (value) => _toggleBehavior(behavior, value),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _deleteBehavior(behavior),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddBehaviorDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Behavior'),
      ),
    );
  }
}
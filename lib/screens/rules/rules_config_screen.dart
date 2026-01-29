import 'package:flutter/material.dart';
import '../../models/class_model.dart';
import '../../models/rule_config_model.dart';
import '../../services/rules_service.dart';

class RulesConfigScreen extends StatefulWidget {
  final ClassModel classModel;

  const RulesConfigScreen({
    super.key,
    required this.classModel,
  });

  @override
  State<RulesConfigScreen> createState() => _RulesConfigScreenState();
}

class _RulesConfigScreenState extends State<RulesConfigScreen> {
  final _rulesService = RulesService();
  RuleConfigModel? _rules;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadRules();
  }

  Future<void> _loadRules() async {
    setState(() => _isLoading = true);
    try {
      final rules = await _rulesService.getRulesForClass(widget.classModel.id);
      setState(() {
        _rules = rules;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading rules: $e')),
        );
      }
    }
  }

  Future<void> _saveRules() async {
    if (_rules == null) return;

    setState(() => _isSaving = true);
    try {
      await _rulesService.saveRules(
        classId: widget.classModel.id,
        rules: _rules!,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rules saved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving rules: $e')),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _resetToDefaults() async {
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset to Defaults'),
        content: const Text('Are you sure you want to reset all rules to default values?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (shouldReset == true) {
      setState(() {
        _rules = RuleConfigModel.defaultConfig();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Rules Configuration')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_rules == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Rules Configuration')),
        body: const Center(child: Text('Failed to load rules')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rules Configuration'),
        actions: [
          TextButton(
            onPressed: _resetToDefaults,
            child: const Text('Reset to Defaults'),
          ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isSaving ? null : _saveRules,
            tooltip: 'Save',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Text(
            'Positive Rewards',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.green[700],
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          ..._rules!.positiveThresholds.map((threshold) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green[100],
                    child: Text(
                      '${threshold.count}',
                      style: TextStyle(color: Colors.green[900]),
                    ),
                  ),
                  title: Text(threshold.action),
                  subtitle: Text('At ${threshold.count} positive points'),
                ),
              )),
          const SizedBox(height: 24),
          Text(
            'Negative Consequences',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.red[700],
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          ..._rules!.negativeThresholds.map((threshold) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.red[100],
                    child: Text(
                      '${threshold.count}',
                      style: TextStyle(color: Colors.red[900]),
                    ),
                  ),
                  title: Text(threshold.action),
                  subtitle: Text('At ${threshold.count} negative points'),
                ),
              )),
          const SizedBox(height: 16),
          Text(
            'Note: Rules are evaluated in real-time during sessions.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
          ),
        ],
      ),
    );
  }
}
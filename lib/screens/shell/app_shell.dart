// File: lib/screens/shell/app_shell.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../dashboard/dashboard_home_screen.dart';
import '../classes/classes_screen.dart';
import '../schedule/schedule_screen.dart';
import '../classes/class_details_screen.dart';
import '../../models/class_model.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  void _goTo(int index) {
    setState(() => _selectedIndex = index);
    Navigator.of(context).pop(); // close drawer
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  void _openClass(ClassModel classModel) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ClassDetailsScreen(classModel: classModel),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? 'Teacher';

    final pages = <Widget>[
      DashboardHomeScreen(displayName: displayName),
      ClassesScreen(onOpenClass: _openClass),
      const ScheduleScreen(),
      const _SettingsPlaceholder(),
    ];

    String title() {
      switch (_selectedIndex) {
        case 0:
          return 'Dashboard';
        case 1:
          return 'Classes';
        case 2:
          return 'Schedule';
        default:
          return 'Settings';
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(title())),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BehaviorBoard',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Welcome, $displayName',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Dashboard'),
              selected: _selectedIndex == 0,
              onTap: () => _goTo(0),
            ),
            ListTile(
              leading: const Icon(Icons.class_outlined),
              title: const Text('Classes'),
              selected: _selectedIndex == 1,
              onTap: () => _goTo(1),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: const Text('Schedule'),
              selected: _selectedIndex == 2,
              onTap: () => _goTo(2),
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              selected: _selectedIndex == 3,
              onTap: () => _goTo(3),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () async {
                Navigator.of(context).pop();
                await _logout();
              },
            ),
          ],
        ),
      ),
      body: pages[_selectedIndex],
    );
  }
}

class _SettingsPlaceholder extends StatelessWidget {
  const _SettingsPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Settings (coming soon)'));
  }
}

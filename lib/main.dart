import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'presentation/screens/dashboard_screen.dart';
import 'presentation/screens/study_session_screen.dart';
import 'presentation/screens/analytics_screen.dart';
import 'presentation/screens/tasks_screen.dart';
import 'presentation/screens/reminders_screen.dart';
import 'presentation/screens/settings_screen.dart';
import 'presentation/screens/login_screen.dart';
import 'core/theme/app_theme.dart';
import 'data/database/database_helper.dart';
import 'data/services/auth_service.dart';
import 'data/services/task_seeder.dart';
import 'data/services/smart_notification_manager.dart';
import 'data/services/background_task_manager.dart';
import 'data/services/reminder_service.dart';
import 'data/services/app_usage_tracker.dart';
import 'data/services/background_service_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize database
  try {
    await DatabaseHelper.instance.database;
    print('✅ Database initialized');
  } catch (e) {
    print('❌ Error initializing database: $e');
  }
  
  // Seed default tasks on first launch
  try {
    await TaskSeeder().seedDefaultTasks();
    print('✅ Default tasks seeded');
  } catch (e) {
    print('❌ Error seeding tasks: $e');
  }
  
  // Initialize smart notifications
  try {
    final notificationManager = SmartNotificationManager();
    await notificationManager.initialize();
    print('✅ Notifications initialized');
  } catch (e) {
    print('❌ Error initializing notifications: $e');
  }
  
  // Initialize background tasks for periodic behavior checks
  try {
    final backgroundTaskManager = BackgroundTaskManager();
    await backgroundTaskManager.initialize();
    print('✅ Background tasks initialized');
  } catch (e) {
    print('❌ Error initializing background tasks: $e');
  }
  
  // Initialize reminder service for custom study reminders
  try {
    final reminderService = ReminderService();
    await reminderService.initialize();
    print('✅ Reminder service initialized');
  } catch (e) {
    print('❌ Error initializing reminder service: $e');
  }
  
  // START CONTINUOUS APP USAGE TRACKING
  try {
    final appUsageTracker = AppUsageTracker();
    await appUsageTracker.startTracking();
    print('✅ Continuous app usage tracking started!');
  } catch (e) {
    print('❌ Error starting app usage tracking: $e');
  }
  
  // START BACKGROUND SERVICE (Android/Windows)
  try {
    final backgroundService = BackgroundServiceManager();
    await backgroundService.startService();
    print('✅ Background service initialized!');
  } catch (e) {
    print('❌ Error starting background service: $e');
  }
  
  runApp(
    const ProviderScope(
      child: FocusMindApp(),
    ),
  );
}

class FocusMindApp extends StatelessWidget {
  const FocusMindApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FocusMind',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const AuthWrapper(),
    );
  }
}

/// Wrapper to check authentication status
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: AuthService().isLoggedIn(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        
        // For now, always show the main navigation (skip login)
        // Users can login from settings if they want to sync
        return const MainNavigationScreen();
      },
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    DashboardScreen(),
    StudySessionScreen(),
    AnalyticsScreen(),
    TasksScreen(),
    RemindersScreen(),
    SettingsScreen(),
  ];

  final List<NavigationDestination> _destinations = const [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: 'Dashboard',
    ),
    NavigationDestination(
      icon: Icon(Icons.school_outlined),
      selectedIcon: Icon(Icons.school),
      label: 'Study',
    ),
    NavigationDestination(
      icon: Icon(Icons.analytics_outlined),
      selectedIcon: Icon(Icons.analytics),
      label: 'Analytics',
    ),
    NavigationDestination(
      icon: Icon(Icons.task_outlined),
      selectedIcon: Icon(Icons.task),
      label: 'Tasks',
    ),
    NavigationDestination(
      icon: Icon(Icons.alarm_outlined),
      selectedIcon: Icon(Icons.alarm),
      label: 'Reminders',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width >= 600;

    if (isDesktop) {
      // Desktop layout with NavigationRail
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              labelType: NavigationRailLabelType.all,
              destinations: _destinations.map((dest) {
                return NavigationRailDestination(
                  icon: dest.icon,
                  selectedIcon: dest.selectedIcon,
                  label: Text(dest.label),
                );
              }).toList(),
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: _screens[_currentIndex],
            ),
          ],
        ),
      );
    } else {
      // Mobile layout with NavigationBar
      return Scaffold(
        body: _screens[_currentIndex],
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: _destinations,
        ),
      );
    }
  }
}

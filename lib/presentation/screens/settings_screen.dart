import 'package:flutter/material.dart';
import 'allowed_apps_screen.dart';
import 'login_screen.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/sync_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          // Study Settings
          _buildSectionHeader(context, 'Study Settings'),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Default Study Duration'),
            subtitle: const Text('50 minutes'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Navigate to duration settings
            },
          ),
          ListTile(
            leading: const Icon(Icons.coffee_outlined),
            title: const Text('Break Duration'),
            subtitle: const Text('5 minutes'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Navigate to break settings
            },
          ),
          ListTile(
            leading: const Icon(Icons.block),
            title: const Text('Allowed Apps'),
            subtitle: const Text('Select apps to access during study sessions'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AllowedAppsScreen()),
              );
            },
          ),

          const Divider(),

          // Cloud Sync
          _buildSectionHeader(context, 'Cloud Sync'),
          const _CloudSyncSection(),

          const Divider(),

          // Notifications
          _buildSectionHeader(context, 'Notifications'),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Distraction Warnings'),
            subtitle: const Text('Alert when using distraction apps'),
            value: true,
            onChanged: (value) {},
          ),
          SwitchListTile(
            secondary: const Icon(Icons.celebration_outlined),
            title: const Text('Motivational Messages'),
            subtitle: const Text('Receive encouragement and progress updates'),
            value: true,
            onChanged: (value) {},
          ),
          SwitchListTile(
            secondary: const Icon(Icons.alarm),
            title: const Text('Break Reminders'),
            subtitle: const Text('Get notified when break time ends'),
            value: true,
            onChanged: (value) {},
          ),

          const Divider(),

          // Privacy & Data
          _buildSectionHeader(context, 'Privacy & Data'),
          ListTile(
            leading: const Icon(Icons.security_outlined),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Show privacy policy
            },
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Export Data'),
            subtitle: const Text('Download your study data'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Export data
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Delete All Data'),
            subtitle: const Text('Permanently remove all stored data'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              _showDeleteConfirmation(context);
            },
          ),

          const Divider(),

          // Permissions
          _buildSectionHeader(context, 'Permissions'),
          ListTile(
            leading: const Icon(Icons.analytics_outlined),
            title: const Text('Usage Stats Permission'),
            subtitle: const Text('Required for app monitoring'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Request usage stats permission
            },
          ),

          const Divider(),

          // About
          _buildSectionHeader(context, 'About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Version'),
            subtitle: const Text('1.0.0'),
          ),
          ListTile(
            leading: const Icon(Icons.code),
            title: const Text('Open Source Licenses'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              showLicensePage(context: context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete All Data?'),
        content: const Text(
          'This will permanently delete all your study sessions, analytics, and settings. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              // Delete all data
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All data deleted')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

/// Cloud sync section widget
class _CloudSyncSection extends StatefulWidget {
  const _CloudSyncSection();

  @override
  State<_CloudSyncSection> createState() => _CloudSyncSectionState();
}

class _CloudSyncSectionState extends State<_CloudSyncSection> {
  final _authService = AuthService();
  final _syncService = SyncService();
  bool _isLoggedIn = false;
  bool _isSyncing = false;
  String? _userEmail;

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final loggedIn = await _authService.isLoggedIn();
    if (loggedIn) {
      try {
        final user = await _authService.getCurrentUser();
        setState(() {
          _isLoggedIn = true;
          _userEmail = user['email'];
        });
      } catch (e) {
        setState(() {
          _isLoggedIn = false;
        });
      }
    }
  }

  Future<void> _syncData() async {
    setState(() {
      _isSyncing = true;
    });

    try {
      final result = await _syncService.syncAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: result.success ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sync failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isSyncing = false;
      });
    }
  }

  Future<void> _logout() async {
    await _authService.logout();
    setState(() {
      _isLoggedIn = false;
      _userEmail = null;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logged out successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoggedIn) {
      return Column(
        children: [
          ListTile(
            leading: const Icon(Icons.account_circle),
            title: const Text('Logged in as'),
            subtitle: Text(_userEmail ?? 'Unknown'),
          ),
          ListTile(
            leading: _isSyncing
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload),
            title: const Text('Sync Data'),
            subtitle: const Text('Upload local data to cloud'),
            trailing: const Icon(Icons.chevron_right),
            enabled: !_isSyncing,
            onTap: _syncData,
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _logout,
          ),
        ],
      );
    } else {
      return ListTile(
        leading: const Icon(Icons.cloud_off),
        title: const Text('Not logged in'),
        subtitle: const Text('Login to sync your data across devices'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          ).then((_) => _checkLoginStatus());
        },
      );
    }
  }
}

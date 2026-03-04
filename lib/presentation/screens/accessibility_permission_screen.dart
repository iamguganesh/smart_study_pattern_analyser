import 'package:flutter/material.dart';
import '../platform/usage_stats_channel.dart';

/// Screen to guide user through enabling accessibility service
class AccessibilityPermissionScreen extends StatefulWidget {
  const AccessibilityPermissionScreen({Key? key}) : super(key: key);

  @override
  State<AccessibilityPermissionScreen> createState() => _AccessibilityPermissionScreenState();
}

class _AccessibilityPermissionScreenState extends State<AccessibilityPermissionScreen> {
  final UsageStatsChannel _channel = UsageStatsChannel();
  bool _isChecking = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enable App Blocking'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.security,
              size: 100,
              color: Colors.deepPurple,
            ),
            const SizedBox(height: 32),
            const Text(
              'Enable Accessibility Service',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'FocusMind needs accessibility permission to block distracting apps during study sessions.',
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            _buildStep(1, 'Tap "Open Settings" below'),
            const SizedBox(height: 12),
            _buildStep(2, 'Find "FocusMind" in the list'),
            const SizedBox(height: 12),
            _buildStep(3, 'Toggle the switch to ON'),
            const SizedBox(height: 12),
            _buildStep(4, 'Tap "Allow" on the confirmation'),
            const SizedBox(height: 12),
            _buildStep(5, 'Return to this app'),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _openSettings,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Open Settings',
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _checkAndContinue,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isChecking
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'I\'ve Enabled It',
                      style: TextStyle(fontSize: 18),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(int number, String text) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.deepPurple,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ],
    );
  }

  Future<void> _openSettings() async {
    await _channel.requestAccessibilityPermission();
  }

  Future<void> _checkAndContinue() async {
    setState(() => _isChecking = true);

    // Wait a bit for settings to update
    await Future.delayed(const Duration(milliseconds: 500));

    final isEnabled = await _channel.isAccessibilityEnabled();

    setState(() => _isChecking = false);

    if (isEnabled) {
      if (mounted) {
        Navigator.of(context).pop(true); // Return success
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Accessibility service is not enabled yet. Please enable it in Settings.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }
}

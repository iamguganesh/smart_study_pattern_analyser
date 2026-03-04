import 'dart:async';
import 'dart:io' show Platform;
import '../models/app_usage_model.dart';
import '../repositories/app_usage_repository.dart';
import '../../platform/usage_stats_channel.dart';
import 'notification_service.dart';

/// Continuous background app usage tracker
/// Tracks all app usage, not just during study sessions
class AppUsageTracker {
  static final AppUsageTracker _instance = AppUsageTracker._internal();
  factory AppUsageTracker() => _instance;
  AppUsageTracker._internal();

  final AppUsageRepository _repository = AppUsageRepository();
  final UsageStatsChannel _usageStatsChannel = UsageStatsChannel();

  Timer? _trackingTimer;
  String? _currentApp;
  DateTime? _currentAppStartTime;
  bool _isTracking = false;

  /// Start continuous app usage tracking
  Future<void> startTracking() async {
    if (_isTracking) {
      print('App usage tracking already running');
      return;
    }

    print('Starting continuous app usage tracking...');
    _isTracking = true;

    // Track every 5 seconds
    _trackingTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      await _trackCurrentApp();
    });
    
    // Show startup notification if background service is enabled
    // This helps user verify it's working
    try {
        final notification = NotificationService();
        await notification.showNotification(
            id: 999,
            title: 'Focus Tracking Active',
            body: 'Monitoring your app usage in background 📱',
        );
    } catch (e) {
        print('Error showing startup notification: $e');
    }
  }

  /// Stop tracking
  void stopTracking() {
    print('Stopping app usage tracking');
    _trackingTimer?.cancel();
    _isTracking = false;
    
    // Save current app if any
    if (_currentApp != null && _currentAppStartTime != null) {
      _saveAppUsage(_currentApp!, _currentAppStartTime!);
    }
    
    _currentApp = null;
    _currentAppStartTime = null;
  }

  /// Track the current foreground app
  Future<void> _trackCurrentApp() async {
    print('DEBUG: _trackCurrentApp started');
    try {
      // Get current foreground app
      print('DEBUG: Calling getCurrentForegroundApp...');
      final appName = await _usageStatsChannel.getCurrentForegroundApp();
      print('DEBUG: getCurrentForegroundApp returned: $appName');

      if (appName == null || appName.isEmpty) {
        print('DEBUG: appName is null or empty, exiting _trackCurrentApp');
        return;
      }

      // Check if app changed
      if (_currentApp != appName) {
        print('DEBUG: App change detected: $_currentApp -> $appName');
        // Save previous app usage
        if (_currentApp != null && _currentAppStartTime != null) {
          print('DEBUG: Saving previous app usage: $_currentApp');
          await _saveAppUsage(_currentApp!, _currentAppStartTime!);
        }

        // Start tracking new app
        _currentApp = appName;
        _currentAppStartTime = DateTime.now();
        print('Now tracking: $appName');
      }
      print('DEBUG: _trackCurrentApp finished successfully');
    } catch (e) {
      print('Error tracking app usage: $e');
    }
  }

  /// Save app usage to database
  Future<void> _saveAppUsage(String appName, DateTime startTime) async {
    try {
      final endTime = DateTime.now();
      final duration = endTime.difference(startTime).inSeconds;

      // Only save if duration > 3 seconds (ignore very quick switches)
      if (duration < 3) {
        return;
      }

      final usage = AppUsageModel(
        sessionId: 0, // No session (background tracking)
        packageName: appName,
        appName: appName,
        startTime: startTime,
        endTime: endTime,
        durationSeconds: duration,
        isDistraction: _isDistractingApp(appName),
      );

      await _repository.createUsageRecord(usage);
      print('Saved app usage: $appName (${duration}s)');
    } catch (e) {
      print('Error saving app usage: $e');
    }
  }

  /// Check if app is potentially distracting
  bool _isDistractingApp(String appName) {
    const distractingApps = [
      'youtube',
      'instagram',
      'facebook',
      'tiktok',
      'twitter',
      'reddit',
      'netflix',
      'game',
      'gaming',
      'discord',
      'whatsapp',
      'telegram',
    ];

    final appLower = appName.toLowerCase();
    return distractingApps.any((app) => appLower.contains(app));
  }

  bool get isTracking => _isTracking;
}

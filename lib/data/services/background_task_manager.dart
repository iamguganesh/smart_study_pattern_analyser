import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import '../services/smart_notification_manager.dart';

class BackgroundTaskManager {
  static final BackgroundTaskManager _instance = BackgroundTaskManager._internal();
  factory BackgroundTaskManager() => _instance;
  BackgroundTaskManager._internal();

  Timer? _periodicTimer;
  final SmartNotificationManager _notificationManager = SmartNotificationManager();

  /// Initialize background tasks
  Future<void> initialize() async {
    // Initialize notification manager
    await _notificationManager.initialize();
    
    // Start periodic checks every 30 minutes
    _startPeriodicChecks();
  }

  /// Start periodic behavior checks
  void _startPeriodicChecks() {
    // Cancel existing timer if any
    _periodicTimer?.cancel();
    
    // Create periodic timer (30 minutes)
    _periodicTimer = Timer.periodic(
      const Duration(minutes: 30),
      (timer) async {
        try {
          await _notificationManager.checkAndNotify();
        } catch (e) {
          print('Periodic check error: $e');
        }
      },
    );
    
    // Also do an initial check after 5 minutes
    Timer(const Duration(minutes: 5), () async {
      try {
        await _notificationManager.checkAndNotify();
      } catch (e) {
        print('Initial check error: $e');
      }
    });
  }

  /// Cancel all background tasks
  Future<void> cancelAll() async {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  /// Manually trigger a behavior check (for testing)
  Future<void> triggerCheck() async {
    await _notificationManager.checkAndNotify();
  }
}


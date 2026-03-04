import 'package:flutter/services.dart';
import 'dart:io' show Platform;

/// Background service manager for continuous app usage tracking
/// Works on both Android and Windows
class BackgroundServiceManager {
  static final BackgroundServiceManager _instance = BackgroundServiceManager._internal();
  factory BackgroundServiceManager() => _instance;
  BackgroundServiceManager._internal();

  static const MethodChannel _channel = MethodChannel('com.focusmind/usage_stats');
  
  bool _isRunning = false;

  /// Start background service
  Future<bool> startService() async {
    if (_isRunning) {
      print('Background service already running');
      return true;
    }

    try {
      if (Platform.isAndroid) {
        // Start Android Foreground Service
        final result = await _channel.invokeMethod('startBackgroundService');
        _isRunning = result == true;
        print('✅ Android background service started');
        return _isRunning;
      } else if (Platform.isWindows) {
        // Windows: Use existing AppUsageTracker
        // Already started in main.dart
        _isRunning = true;
        print('✅ Windows background tracking active');
        return true;
      } else {
        print('⚠️ Background service not supported on this platform');
        return false;
      }
    } catch (e) {
      print('❌ Error starting background service: $e');
      return false;
    }
  }

  /// Stop background service
  Future<bool> stopService() async {
    if (!_isRunning) {
      print('Background service not running');
      return true;
    }

    try {
      if (Platform.isAndroid) {
        final result = await _channel.invokeMethod('stopBackgroundService');
        _isRunning = !(result == true);
        print('Background service stopped');
        return result == true;
      } else if (Platform.isWindows) {
        // Windows: Stop AppUsageTracker
        _isRunning = false;
        print('Windows background tracking stopped');
        return true;
      }
      return true;
    } catch (e) {
      print('Error stopping background service: $e');
      return false;
    }
  }

  /// Check if service is running
  bool get isRunning => _isRunning;
}

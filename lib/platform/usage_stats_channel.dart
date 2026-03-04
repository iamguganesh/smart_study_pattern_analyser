import 'dart:io' show Platform;
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'mock_usage_data.dart';
import '../data/models/installed_app_model.dart';

class UsageStatsChannel {
  static const MethodChannel _channel = MethodChannel('com.focusmind/usage_stats');
  static final MockUsageData _mockData = MockUsageData();

  /// Check if running on mobile platform (Android/iOS)
  bool get _isMobile => Platform.isAndroid || Platform.isIOS;
  
  /// Check if running on desktop platform (Windows/Linux/macOS)
  bool get _isDesktop => Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  /// Request usage stats permission from user
  /// Opens Android settings page for usage access
  /// Desktop platforms don't require special permissions
  Future<bool> requestPermission() async {
    if (_isDesktop) {
      // Desktop platforms don't require special permissions
      // But we can check if we can successfully query processes
      try {
        final bool result = await _channel.invokeMethod('requestPermission');
        return result;
      } on PlatformException catch (e) {
        print('Error checking permission on desktop: ${e.message}');
        return true; // Use default true for now as Windows usually allows this
      }
    }
    
    if (!_isMobile) {
      print('Usage stats not available on ${Platform.operatingSystem}');
      return true;
    }
    
    try {
      final bool result = await _channel.invokeMethod('requestPermission');
      return result;
    } on PlatformException catch (e) {
      print('Error requesting permission: ${e.message}');
      return false;
    }
  }

  /// Check if usage stats permission is granted
  Future<bool> hasPermission() async {
    if (_isDesktop) {
      // Desktop platforms don't require special permissions
      return true;
    }
    
    if (!_isMobile) {
      return true;
    }
    
    try {
      final bool result = await _channel.invokeMethod('hasPermission');
      return result;
    } on PlatformException catch (e) {
      print('Error checking permission: ${e.message}');
      return false;
    }
  }

  /// Get current foreground app package name
  Future<String?> getCurrentForegroundApp() async {
    // Windows is now supported natively
    if (_isDesktop || _isMobile) {
      try {
        final String? result = await _channel.invokeMethod('getCurrentForegroundApp');
        return result;
      } on PlatformException catch (e) {
        print('Error getting foreground app: ${e.message}');
        return null; // Don't fall back to mock data
      }
    }
    
    // Fallback to mock data ONLY for unsupported platforms
    return _mockData.getCurrentForegroundApp();
  }

  /// Get usage stats for a time range
  /// Returns list of maps with: packageName, appName, totalTimeInForeground
  Future<List<Map<String, dynamic>>> getUsageStats({
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    // Windows is now supported natively (returns empty list if not tracking)
    if (_isDesktop || _isMobile) {
      try {
        final List<dynamic> result = await _channel.invokeMethod('getUsageStats', {
          'startTime': startTime.millisecondsSinceEpoch,
          'endTime': endTime.millisecondsSinceEpoch,
        });
        
        return result.map((item) => Map<String, dynamic>.from(item)).toList();
      } on PlatformException catch (e) {
        print('Error getting usage stats: ${e.message}');
        return [];
      }
    }
    
    return _mockData.getUsageStats(startTime: startTime, endTime: endTime);
  }

  /// Get app name from package name
  Future<String?> getAppName(String packageName) async {
    if (_isDesktop || _isMobile) {
      try {
        final String? result = await _channel.invokeMethod('getAppName', {
          'packageName': packageName,
        });
        return result;
      } on PlatformException catch (e) {
        print('Error getting app name: ${e.message}');
        return null;
      }
    }
    
    // Fallback to mock data
    return _mockData.getAppName(packageName);
  }
  
  /// Android-specific: Check if accessibility service is enabled
  Future<bool> isAccessibilityEnabled() async {
    if (!Platform.isAndroid) return true; // Not needed on other platforms
    
    try {
      final bool result = await _channel.invokeMethod('isAccessibilityEnabled');
      return result;
    } on PlatformException catch (e) {
      print('Error checking accessibility: ${e.message}');
      return false;
    }
  }
  
  /// Android-specific: Open accessibility settings
  Future<void> requestAccessibilityPermission() async {
    if (!Platform.isAndroid) return;
    
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } on PlatformException catch (e) {
      print('Error opening accessibility settings: ${e.message}');
    }
  }

  /// Get list of all installed apps
  /// On Windows, returns currently running applications
  Future<List<Map<String, dynamic>>> getInstalledApps() async {
    if (_isDesktop || _isMobile) {
      try {
        final List<dynamic> result = await _channel.invokeMethod('getInstalledApps');
        if (result.isNotEmpty) {
          return result.map((item) => Map<String, dynamic>.from(item)).toList();
        }
        // If empty, fall back to mock data
        print('Platform channel returned empty list, using mock data');
        return _mockData.getInstalledApps();
      } on PlatformException catch (e) {
        print('Error getting installed apps: ${e.message}, using mock data');
        return _mockData.getInstalledApps();
      }
    }
    
    // Fallback to mock data
    return _mockData.getInstalledApps();
  }

  /// Get list of installed apps as InstalledAppModel objects
  Future<List<InstalledAppModel>> getInstalledAppsWithIcons() async {
    final apps = await getInstalledApps();
    return apps.map((app) {
      return InstalledAppModel(
        packageName: app['packageName'] as String,
        appName: app['appName'] as String,
        iconBytes: app['iconBytes'] as Uint8List?,
        isSystemApp: (app['isSystemApp'] as bool?) ?? false,
      );
    }).toList();
  }

  /// Get app icon as bytes for a specific package
  Future<Uint8List?> getAppIcon(String packageName) async {
    if (_isDesktop || _isMobile) {
      try {
        final Uint8List? result = await _channel.invokeMethod('getAppIcon', {
          'packageName': packageName,
        });
        return result;
      } on PlatformException catch (e) {
        print('Error getting app icon: ${e.message}');
        return null;
      }
    }
    return null;
  }

  /// Start app blocking with list of blocked package names
  /// On Android: blocks specified apps using accessibility service
  /// On Windows: terminates blocked apps
  Future<bool> startAppBlockingWithBlockedList(List<String> blockedPackages) async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod('startAppBlocking', {
          'blockedPackages': blockedPackages,
        });
        return true;
      } on PlatformException catch (e) {
        print('Error starting app blocking on Android: ${e.message}');
        return false;
      }
    } else if (Platform.isWindows) {
      try {
        await _channel.invokeMethod('startAppBlocking', {
          'blockedApps': blockedPackages,
        });
        return true;
      } on PlatformException catch (e) {
        print('Error starting app blocking on Windows: ${e.message}');
        return false;
      }
    }
    
    return true; // Other platforms don't support blocking
  }

  /// Start app blocking with list of allowed apps (legacy method)
  /// On Android: blocks all apps except allowed ones using accessibility service
  /// On Windows: terminates non-whitelisted apps
  Future<bool> startAppBlocking(List<String> allowedApps) async {
    if (Platform.isAndroid) {
      try {
        // Get all installed apps
        final allApps = await getInstalledApps();
        
        // Calculate blocked packages (all except allowed)
        final blockedPackages = allApps
            .where((app) {
              final appName = app['appName'] as String;
              // Check if app name matches any allowed app (case-insensitive)
              return !allowedApps.any((allowed) =>
                  appName.toLowerCase().contains(allowed.toLowerCase()) ||
                  allowed.toLowerCase().contains(appName.toLowerCase()));
            })
            .map((app) => app['packageName'] as String)
            .toList();
        
        await _channel.invokeMethod('startAppBlocking', {
          'blockedPackages': blockedPackages,
        });
        return true;
      } on PlatformException catch (e) {
        print('Error starting app blocking on Android: ${e.message}');
        return false;
      }
    } else if (Platform.isWindows) {
      // Existing Windows implementation
      try {
        await _channel.invokeMethod('startAppBlocking', {
          'allowedApps': allowedApps,
        });
        return true;
      } on PlatformException catch (e) {
        print('Error starting app blocking on Windows: ${e.message}');
        return false;
      }
    }
    
    return true; // Other platforms don't support blocking
  }

  /// Stop app blocking
  /// Allows all apps to run normally
  Future<bool> stopAppBlocking() async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod('stopAppBlocking');
        return true;
      } on PlatformException catch (e) {
        print('Error stopping app blocking on Android: ${e.message}');
        return false;
      }
    } else if (Platform.isWindows) {
      try {
        final bool result = await _channel.invokeMethod('stopAppBlocking');
        return result;
      } on PlatformException catch (e) {
        print('Error stopping app blocking on Windows: ${e.message}');
        return false;
      }
    }
    
    return true;
  }

  /// Get list of currently running processes
  Future<List<Map<String, dynamic>>> getRunningProcesses() async {
    if (!_isDesktop) {
      return [];
    }

    try {
      final List<dynamic> result = await _channel.invokeMethod('getRunningProcesses');
      return result.map((item) => Map<String, dynamic>.from(item)).toList();
    } on PlatformException catch (e) {
      print('Error getting running processes: ${e.message}');
      return [];
    }
  }

  /// Terminate a specific process by name
  Future<bool> terminateProcess(String processName) async {
    if (!_isDesktop) {
      return false;
    }

    try {
      final bool result = await _channel.invokeMethod('terminateProcess', {
        'processName': processName,
      });
      return result;
    } on PlatformException catch (e) {
      print('Error terminating process: ${e.message}');
      return false;
    }
  }
}

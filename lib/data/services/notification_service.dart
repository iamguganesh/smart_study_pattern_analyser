import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io' show Platform;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// Initialize notification service
  Future<void> initialize() async {
    if (_initialized) return;
    
    // Skip initialization on Windows as flutter_local_notifications doesn't fully support it
    if (Platform.isWindows) {
      print('⚠️ Notifications not supported on Windows');
      _initialized = true;
      return;
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _initialized = true;
  }

  /// Request notification permissions
  Future<bool> requestPermissions() async {
    if (!_initialized) await initialize();

    // Android 13+ requires runtime permission
    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      return granted ?? false;
    }

    // iOS permissions
    final iosPlugin = _notifications.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    
    if (iosPlugin != null) {
      final granted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return true; // Desktop platforms don't need permission
  }

  /// Show a notification
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) await initialize();
    
    // Skip on Windows
    if (Platform.isWindows) {
      print('Notification (Windows): $title - $body');
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      'smart_notifications',
      'Smart Notifications',
      channelDescription: 'Behavior-based study reminders and encouragement',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(id, title, body, details, payload: payload);
    
    // Track last notification time
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_notification_time', DateTime.now().millisecondsSinceEpoch);
  }

  /// Check if enough time has passed since last notification (cooldown)
  Future<bool> canSendNotification({int cooldownMinutes = 120}) async {
    final prefs = await SharedPreferences.getInstance();
    final lastTime = prefs.getInt('last_notification_time');
    
    if (lastTime == null) return true;
    
    final lastNotification = DateTime.fromMillisecondsSinceEpoch(lastTime);
    final now = DateTime.now();
    final difference = now.difference(lastNotification).inMinutes;
    
    return difference >= cooldownMinutes;
  }

  /// Check if current time is within quiet hours (10 PM - 8 AM)
  bool isQuietHours() {
    final now = DateTime.now();
    final hour = now.hour;
    
    // Quiet hours: 10 PM (22:00) to 8 AM (08:00)
    return hour >= 22 || hour < 8;
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap - could navigate to specific screen
    print('Notification tapped: ${response.payload}');
  }

  /// Cancel all notifications
  Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }
}

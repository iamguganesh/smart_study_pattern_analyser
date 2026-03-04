import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../core/constants/app_constants.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._init();
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  NotificationService._init();

  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create notification channels
    await _createNotificationChannels();
  }

  Future<void> _createNotificationChannels() async {
    // Distraction warnings channel
    const distractionChannel = AndroidNotificationChannel(
      AppConstants.distractionChannelId,
      AppConstants.distractionChannelName,
      description: 'Alerts when using distraction apps during study',
      importance: Importance.high,
    );

    // Study reminders channel
    const reminderChannel = AndroidNotificationChannel(
      AppConstants.reminderChannelId,
      AppConstants.reminderChannelName,
      description: 'Reminders for breaks and study sessions',
      importance: Importance.defaultImportance,
    );

    // Motivation channel
    const motivationChannel = AndroidNotificationChannel(
      AppConstants.motivationChannelId,
      AppConstants.motivationChannelName,
      description: 'Motivational messages and achievements',
      importance: Importance.low,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(distractionChannel);
    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(reminderChannel);
    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(motivationChannel);
  }

  Future<void> showDistractionWarning(String appName) async {
    const androidDetails = AndroidNotificationDetails(
      AppConstants.distractionChannelId,
      AppConstants.distractionChannelName,
      channelDescription: 'Distraction warnings',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      1,
      'Distraction Detected',
      'You\'re using $appName during study time',
      details,
    );
  }

  Future<void> showBreakReminder() async {
    const androidDetails = AndroidNotificationDetails(
      AppConstants.reminderChannelId,
      AppConstants.reminderChannelName,
      channelDescription: 'Study reminders',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      2,
      'Time for a Break!',
      'You\'ve been studying hard. Take a 5-minute break.',
      details,
    );
  }

  Future<void> showReturnToStudyReminder() async {
    const androidDetails = AndroidNotificationDetails(
      AppConstants.reminderChannelId,
      AppConstants.reminderChannelName,
      channelDescription: 'Study reminders',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      3,
      'Break\'s Over!',
      'Time to get back to studying. Let\'s refocus!',
      details,
    );
  }

  Future<void> showMotivationalMessage(String message) async {
    const androidDetails = AndroidNotificationDetails(
      AppConstants.motivationChannelId,
      AppConstants.motivationChannelName,
      channelDescription: 'Motivational messages',
      importance: Importance.low,
      priority: Priority.low,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      4,
      'Great Progress!',
      message,
      details,
    );
  }

  Future<void> showSessionComplete(int durationMinutes, double focusScore) async {
    const androidDetails = AndroidNotificationDetails(
      AppConstants.motivationChannelId,
      AppConstants.motivationChannelName,
      channelDescription: 'Session completion',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      5,
      'Session Complete!',
      'You studied for $durationMinutes minutes with a focus score of ${focusScore.toStringAsFixed(0)}',
      details,
    );
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap
    // Navigate to appropriate screen based on notification
  }

  Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }
}

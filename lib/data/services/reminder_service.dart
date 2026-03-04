import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../repositories/reminder_repository.dart';
import '../models/reminder_model.dart';
import 'notification_service.dart';

class ReminderService {
  static final ReminderService _instance = ReminderService._internal();
  factory ReminderService() => _instance;
  ReminderService._internal();

  final ReminderRepository _repository = ReminderRepository();
  final NotificationService _notificationService = NotificationService();
  Timer? _checkTimer;

  /// Initialize reminder service
  Future<void> initialize() async {
    await _notificationService.initialize();
    await _notificationService.requestPermissions();
    
    // Start checking for due reminders every minute
    _startReminderChecks();
  }

  /// Start periodic checks for due reminders
  void _startReminderChecks() {
    _checkTimer?.cancel();
    
    // Check every minute for due reminders
    _checkTimer = Timer.periodic(const Duration(minutes: 1), (timer) async {
      await _checkAndSendDueReminders();
    });
    
    // Also do an immediate check
    _checkAndSendDueReminders();
  }

  /// Check for due reminders and send notifications
  Future<void> _checkAndSendDueReminders() async {
    try {
      final activeReminders = await _repository.getActiveReminders();
      final now = DateTime.now();
      
      for (final reminder in activeReminders) {
        if (!reminder.isActiveToday()) continue;
        
        // Get the notification time (2 minutes early if enabled)
        final notificationTime = reminder.notificationTime;
        
        // Create today's scheduled time
        final todayScheduled = DateTime(
          now.year,
          now.month,
          now.day,
          notificationTime.hour,
          notificationTime.minute,
        );
        
        // Check if it's time to send notification (within current minute)
        if (_isWithinCurrentMinute(todayScheduled, now)) {
          // Check if we already sent notification today
          if (reminder.lastNotified != null) {
            final lastNotifiedDate = DateTime(
              reminder.lastNotified!.year,
              reminder.lastNotified!.month,
              reminder.lastNotified!.day,
            );
            final todayDate = DateTime(now.year, now.month, now.day);
            
            if (lastNotifiedDate.isAtSameMomentAs(todayDate)) {
              continue; // Already sent today
            }
          }
          
          // Send notification
          await _sendReminderNotification(reminder);
          
          // Update last notified time
          await _repository.updateLastNotified(reminder.id!, now);
          
          // If it's a one-time reminder, disable it
          if (!reminder.isRecurring) {
            await _repository.toggleReminder(reminder.id!, false);
          }
        }
      }
    } catch (e) {
      print('Error checking reminders: $e');
    }
  }

  /// Check if a time is within the current minute
  bool _isWithinCurrentMinute(DateTime target, DateTime now) {
    return target.year == now.year &&
        target.month == now.month &&
        target.day == now.day &&
        target.hour == now.hour &&
        target.minute == now.minute;
  }

  /// Send reminder notification
  Future<void> _sendReminderNotification(ReminderModel reminder) async {
    final minutesUntil = reminder.notifyEarly ? 2 : 0;
    final timeStr = reminder.getFormattedTime();
    
    String title = '⏰ Study Time Reminder';
    String body = reminder.title;
    
    if (minutesUntil > 0) {
      body = '$body - Starting in $minutesUntil minutes!';
    } else {
      body = '$body - It\'s time!';
    }
    
    if (reminder.description != null && reminder.description!.isNotEmpty) {
      body = '$body\n${reminder.description}';
    }
    
    await _notificationService.showNotification(
      id: reminder.id ?? DateTime.now().millisecondsSinceEpoch % 100000,
      title: title,
      body: body,
      payload: 'reminder:${reminder.id}',
    );
  }

  /// Schedule a notification for a specific reminder (for testing)
  Future<void> scheduleReminderNotification(ReminderModel reminder) async {
    await _sendReminderNotification(reminder);
  }

  /// Cancel all reminder checks
  void cancelAll() {
    _checkTimer?.cancel();
    _checkTimer = null;
  }

  /// Get all reminders
  Future<List<ReminderModel>> getAllReminders() async {
    return await _repository.getAllReminders();
  }

  /// Create a new reminder
  Future<ReminderModel> createReminder(ReminderModel reminder) async {
    return await _repository.createReminder(reminder);
  }

  /// Update a reminder
  Future<void> updateReminder(ReminderModel reminder) async {
    await _repository.updateReminder(reminder);
  }

  /// Toggle reminder enabled status
  Future<void> toggleReminder(int id, bool isEnabled) async {
    await _repository.toggleReminder(id, isEnabled);
  }

  /// Delete a reminder
  Future<void> deleteReminder(int id) async {
    await _repository.deleteReminder(id);
  }
}

import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'notification_service.dart';
import 'behavior_analyzer.dart';
import 'user_preferences.dart';

class SmartNotificationManager {
  static final SmartNotificationManager _instance = SmartNotificationManager._internal();
  factory SmartNotificationManager() => _instance;
  SmartNotificationManager._internal();

  final NotificationService _notificationService = NotificationService();
  final BehaviorAnalyzer _behaviorAnalyzer = BehaviorAnalyzer();
  final Random _random = Random();

  /// Initialize the notification manager
  Future<void> initialize() async {
    await _notificationService.initialize();
    await _notificationService.requestPermissions();
  }

  /// Check behavior and send appropriate notification
  Future<void> checkAndNotify() async {
    // FIRST: Check if user is on leave/holiday (Do Not Disturb mode)
    if (await UserPreferences.isDoNotDisturbActive()) {
      return; // Don't disturb on leave days!
    }

    // Respect quiet hours
    if (_notificationService.isQuietHours()) {
      return;
    }

    // Respect cooldown
    if (!await _notificationService.canSendNotification()) {
      return;
    }

    // Check different behavior patterns
    await _checkDistractionUsage();
    await _checkStudyTime();
    await _checkStreak();
    await _checkBreakNeeded();
  }

  /// Check for excessive distraction app usage
  Future<void> _checkDistractionUsage() async {
    final analysis = await _behaviorAnalyzer.analyzeDistractionUsage();
    
    if (analysis != null) {
      final messages = [
        "You've been on ${analysis.topApp} for ${analysis.topAppMinutes} min. Time to focus on your studies! 📚",
        "Noticed you're spending time on ${analysis.topApp}. How about a quick study session? 🎯",
        "Taking a break is good, but don't forget your study goals! You've used ${analysis.topApp} for ${analysis.topAppMinutes} min 💪",
        "${analysis.topAppMinutes} minutes on ${analysis.topApp}! Your brain is ready to learn something new 🧠",
        "Hey! ${analysis.topApp} can wait. Let's make some study progress! ⏰",
      ];
      
      await _sendRandomNotification(
        title: 'Time to Refocus',
        messages: messages,
      );
    }
  }

  /// Check for low study time
  Future<void> _checkStudyTime() async {
    final analysis = await _behaviorAnalyzer.analyzeStudyTime();
    
    if (analysis.isLow) {
      // Check if it's evening
      if (_behaviorAnalyzer.isEveningLowStudy(analysis.totalMinutes)) {
        final messages = [
          "Evening is perfect for focused study. Ready to make progress? 🌙",
          "End your day productively with a study session! ✨",
          "Still time to hit your study goals today! 🎯",
          "The evening calm is ideal for learning. Start now? 🌆",
        ];
        
        await _sendRandomNotification(
          title: 'Evening Motivation',
          messages: messages,
        );
      } else {
        final messages = [
          "Haven't seen much study activity today. Even 15 minutes helps! ⏰",
          "Your brain is ready to learn! Start a quick study session? 🧠",
          "Small steps lead to big results. Begin studying now? 🌟",
          "Just ${60 - analysis.totalMinutes} more minutes to hit 1 hour today! 💪",
          "Every minute counts! Let's add to your study time 📖",
        ];
        
        await _sendRandomNotification(
          title: 'Study Reminder',
          messages: messages,
        );
      }
    }
  }

  /// Check for study streak
  Future<void> _checkStreak() async {
    final analysis = await _behaviorAnalyzer.analyzeStreak();
    
    if (analysis.isSignificant) {
      final messages = [
        "Amazing! ${analysis.days} day streak! Keep the momentum going! 🔥",
        "You're on fire! ${analysis.days} days of consistent studying! 🎉",
        "Consistency is key! ${analysis.days} days strong! 💯",
        "${analysis.days} days in a row! You're building great habits! 🌟",
        "Incredible dedication! ${analysis.days} day streak! Don't break it now! ⚡",
      ];
      
      await _sendRandomNotification(
        title: 'Streak Achievement',
        messages: messages,
      );
    }
  }

  /// Check if user needs a break
  Future<void> _checkBreakNeeded() async {
    final needsBreak = await _behaviorAnalyzer.needsBreak();
    
    if (needsBreak) {
      final messages = [
        "Great focus! Time for a 5-minute break to recharge 🔋",
        "You've been studying hard! Take a breather 😌",
        "Impressive dedication! Rest your mind for a moment 🌸",
        "Your brain needs a quick break. Walk around for 5 minutes! 🚶",
        "Excellent work! Refresh yourself with a short break 💧",
      ];
      
      await _sendRandomNotification(
        title: 'Break Time',
        messages: messages,
      );
    }
  }

  /// Send a random notification from a list of messages
  Future<void> _sendRandomNotification({
    required String title,
    required List<String> messages,
  }) async {
    if (messages.isEmpty) return;
    
    final randomMessage = messages[_random.nextInt(messages.length)];
    
    await _notificationService.showNotification(
      id: DateTime.now().millisecondsSinceEpoch % 100000,
      title: title,
      body: randomMessage,
    );
  }

  /// Start periodic behavior checks (call this from background task)
  Future<void> startPeriodicChecks() async {
    // This would be called by workmanager every 30 minutes
    await checkAndNotify();
  }
}

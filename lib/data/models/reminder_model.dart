import 'dart:convert';

class ReminderModel {
  final int? id;
  final String title;
  final String? description;
  final DateTime scheduledTime;
  final bool isEnabled;
  final List<int> repeatDays; // 0=Sunday, 1=Monday, ..., 6=Saturday
  final bool notifyEarly; // Send 2 minutes before
  final DateTime? lastNotified;
  final DateTime createdAt;

  ReminderModel({
    this.id,
    required this.title,
    this.description,
    required this.scheduledTime,
    this.isEnabled = true,
    this.repeatDays = const [],
    this.notifyEarly = true,
    this.lastNotified,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Get the actual notification time (2 minutes early if enabled)
  DateTime get notificationTime {
    if (notifyEarly) {
      return scheduledTime.subtract(const Duration(minutes: 2));
    }
    return scheduledTime;
  }

  /// Check if reminder should repeat
  bool get isRecurring => repeatDays.isNotEmpty;

  /// Check if reminder is active today
  bool isActiveToday() {
    if (!isEnabled) return false;
    if (!isRecurring) return true; // One-time reminders are always active
    
    final today = DateTime.now().weekday % 7; // Convert to 0=Sunday format
    return repeatDays.contains(today);
  }

  /// Get next occurrence of this reminder
  DateTime? getNextOccurrence() {
    if (!isEnabled) return null;
    
    final now = DateTime.now();
    final todayScheduled = DateTime(
      now.year,
      now.month,
      now.day,
      scheduledTime.hour,
      scheduledTime.minute,
    );

    if (!isRecurring) {
      // One-time reminder
      return todayScheduled.isAfter(now) ? todayScheduled : null;
    }

    // Recurring reminder - find next occurrence
    for (int i = 0; i < 7; i++) {
      final checkDate = now.add(Duration(days: i));
      final checkWeekday = checkDate.weekday % 7;
      
      if (repeatDays.contains(checkWeekday)) {
        final occurrence = DateTime(
          checkDate.year,
          checkDate.month,
          checkDate.day,
          scheduledTime.hour,
          scheduledTime.minute,
        );
        
        if (occurrence.isAfter(now)) {
          return occurrence;
        }
      }
    }
    
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'scheduled_time': scheduledTime.millisecondsSinceEpoch,
      'is_enabled': isEnabled ? 1 : 0,
      'repeat_days': jsonEncode(repeatDays),
      'notify_early': notifyEarly ? 1 : 0,
      'last_notified': lastNotified?.millisecondsSinceEpoch,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ReminderModel.fromMap(Map<String, dynamic> map) {
    return ReminderModel(
      id: map['id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String?,
      scheduledTime: DateTime.fromMillisecondsSinceEpoch(map['scheduled_time'] as int),
      isEnabled: (map['is_enabled'] as int) == 1,
      repeatDays: (jsonDecode(map['repeat_days'] as String) as List<dynamic>)
          .map((e) => e as int)
          .toList(),
      notifyEarly: (map['notify_early'] as int) == 1,
      lastNotified: map['last_notified'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['last_notified'] as int)
          : null,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  ReminderModel copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? scheduledTime,
    bool? isEnabled,
    List<int>? repeatDays,
    bool? notifyEarly,
    DateTime? lastNotified,
    DateTime? createdAt,
  }) {
    return ReminderModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      isEnabled: isEnabled ?? this.isEnabled,
      repeatDays: repeatDays ?? this.repeatDays,
      notifyEarly: notifyEarly ?? this.notifyEarly,
      lastNotified: lastNotified ?? this.lastNotified,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Get formatted time string (e.g., "7:00 PM")
  String getFormattedTime() {
    final hour = scheduledTime.hour;
    final minute = scheduledTime.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  /// Get formatted repeat days string (e.g., "Mon, Wed, Fri")
  String getFormattedRepeatDays() {
    if (!isRecurring) return 'One-time';
    
    const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final sortedDays = List<int>.from(repeatDays)..sort();
    return sortedDays.map((day) => dayNames[day]).join(', ');
  }
}

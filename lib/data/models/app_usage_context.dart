enum UsageIntent {
  study,
  break_time,
  distraction,
}

class AppUsageContext {
  final int? id;
  final String packageName;
  final String? appName;
  final DateTime startTime;
  final int durationSeconds;
  final bool duringStudySession;
  final int openCountLastHour;
  final UsageIntent? userIntent;
  final double? mlPredictedScore; // 0-1 score (0=productive, 1=distraction)
  final bool isAnomaly;
  final DateTime timestamp;

  AppUsageContext({
    this.id,
    required this.packageName,
    this.appName,
    required this.startTime,
    required this.durationSeconds,
    required this.duringStudySession,
    required this.openCountLastHour,
    this.userIntent,
    this.mlPredictedScore,
    this.isAnomaly = false,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Get duration in minutes
  int get durationMinutes => durationSeconds ~/ 60;

  /// Check if this is a short burst (< 5 minutes)
  bool get isShortBurst => durationSeconds < 300;

  /// Check if this is a long session (> 15 minutes)
  bool get isLongSession => durationSeconds > 900;

  /// Check if usage is frequent (> 5 times in last hour)
  bool get isFrequentUsage => openCountLastHour > 5;

  /// Get time of day category
  String get timeOfDayCategory {
    final hour = startTime.hour;
    if (hour >= 6 && hour < 12) return 'morning';
    if (hour >= 12 && hour < 17) return 'afternoon';
    if (hour >= 17 && hour < 21) return 'evening';
    return 'night';
  }

  /// Check if during typical study hours (9 AM - 9 PM)
  bool get isDuringStudyHours {
    final hour = startTime.hour;
    return hour >= 9 && hour < 21;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'package_name': packageName,
      'app_name': appName,
      'start_time': startTime.millisecondsSinceEpoch,
      'duration_seconds': durationSeconds,
      'during_study_session': duringStudySession ? 1 : 0,
      'open_count_last_hour': openCountLastHour,
      'user_intent': userIntent?.name,
      'ml_predicted_score': mlPredictedScore,
      'is_anomaly': isAnomaly ? 1 : 0,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  factory AppUsageContext.fromMap(Map<String, dynamic> map) {
    return AppUsageContext(
      id: map['id'] as int?,
      packageName: map['package_name'] as String,
      appName: map['app_name'] as String?,
      startTime: DateTime.fromMillisecondsSinceEpoch(map['start_time'] as int),
      durationSeconds: map['duration_seconds'] as int,
      duringStudySession: (map['during_study_session'] as int) == 1,
      openCountLastHour: map['open_count_last_hour'] as int,
      userIntent: map['user_intent'] != null
          ? UsageIntent.values.firstWhere((e) => e.name == map['user_intent'])
          : null,
      mlPredictedScore: (map['ml_predicted_score'] as num?)?.toDouble(),
      isAnomaly: (map['is_anomaly'] as int) == 1,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
    );
  }

  AppUsageContext copyWith({
    int? id,
    String? packageName,
    String? appName,
    DateTime? startTime,
    int? durationSeconds,
    bool? duringStudySession,
    int? openCountLastHour,
    UsageIntent? userIntent,
    double? mlPredictedScore,
    bool? isAnomaly,
    DateTime? timestamp,
  }) {
    return AppUsageContext(
      id: id ?? this.id,
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      startTime: startTime ?? this.startTime,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      duringStudySession: duringStudySession ?? this.duringStudySession,
      openCountLastHour: openCountLastHour ?? this.openCountLastHour,
      userIntent: userIntent ?? this.userIntent,
      mlPredictedScore: mlPredictedScore ?? this.mlPredictedScore,
      isAnomaly: isAnomaly ?? this.isAnomaly,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

/// Analysis result for app usage
class UsageAnalysis {
  final bool needsUserConfirmation;
  final UsageIntent? suggestedIntent;
  final double confidence; // 0-1
  final String reason;

  UsageAnalysis({
    required this.needsUserConfirmation,
    this.suggestedIntent,
    required this.confidence,
    required this.reason,
  });

  bool get isHighConfidence => confidence >= 0.7;
  bool get isLowConfidence => confidence < 0.5;
}

class AppUsageModel {
  final int? id;
  final int sessionId;
  final String packageName;
  final String? appName;
  final String? category; // 'study', 'distraction', 'neutral', 'break'
  final DateTime startTime;
  final DateTime? endTime;
  final int? durationSeconds;
  final bool isDistraction;

  AppUsageModel({
    this.id,
    required this.sessionId,
    required this.packageName,
    this.appName,
    this.category,
    required this.startTime,
    this.endTime,
    this.durationSeconds,
    this.isDistraction = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'package_name': packageName,
      'app_name': appName,
      'category': category,
      'start_time': startTime.millisecondsSinceEpoch,
      'end_time': endTime?.millisecondsSinceEpoch,
      'duration_seconds': durationSeconds,
      'is_distraction': isDistraction ? 1 : 0,
    };
  }

  factory AppUsageModel.fromMap(Map<String, dynamic> map) {
    return AppUsageModel(
      id: map['id'] as int?,
      sessionId: map['session_id'] as int,
      packageName: map['package_name'] as String,
      appName: map['app_name'] as String?,
      category: map['category'] as String?,
      startTime: DateTime.fromMillisecondsSinceEpoch(map['start_time'] as int),
      endTime: map['end_time'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['end_time'] as int)
          : null,
      durationSeconds: map['duration_seconds'] as int?,
      isDistraction: (map['is_distraction'] as int?) == 1,
    );
  }

  AppUsageModel copyWith({
    int? id,
    int? sessionId,
    String? packageName,
    String? appName,
    String? category,
    DateTime? startTime,
    DateTime? endTime,
    int? durationSeconds,
    bool? isDistraction,
  }) {
    return AppUsageModel(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      category: category ?? this.category,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      isDistraction: isDistraction ?? this.isDistraction,
    );
  }
}

class StudySessionModel {
  final int? id;
  final DateTime startTime;
  final DateTime? endTime;
  final int? durationMinutes;
  final int plannedDurationMinutes;
  final int breakDurationMinutes;
  final String status; // 'active', 'break', 'completed', 'cancelled'
  final double? focusScore;
  final int distractionCount;
  final int appSwitchCount;
  final DateTime createdAt;

  StudySessionModel({
    this.id,
    required this.startTime,
    this.endTime,
    this.durationMinutes,
    required this.plannedDurationMinutes,
    required this.breakDurationMinutes,
    required this.status,
    this.focusScore,
    this.distractionCount = 0,
    this.appSwitchCount = 0,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'start_time': startTime.millisecondsSinceEpoch,
      'end_time': endTime?.millisecondsSinceEpoch,
      'duration_minutes': durationMinutes,
      'planned_duration_minutes': plannedDurationMinutes,
      'break_duration_minutes': breakDurationMinutes,
      'status': status,
      'focus_score': focusScore,
      'distraction_count': distractionCount,
      'app_switch_count': appSwitchCount,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory StudySessionModel.fromMap(Map<String, dynamic> map) {
    return StudySessionModel(
      id: map['id'] as int?,
      startTime: DateTime.fromMillisecondsSinceEpoch(map['start_time'] as int),
      endTime: map['end_time'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['end_time'] as int)
          : null,
      durationMinutes: map['duration_minutes'] as int?,
      plannedDurationMinutes: map['planned_duration_minutes'] as int,
      breakDurationMinutes: map['break_duration_minutes'] as int,
      status: map['status'] as String,
      focusScore: map['focus_score'] as double?,
      distractionCount: map['distraction_count'] as int? ?? 0,
      appSwitchCount: map['app_switch_count'] as int? ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  StudySessionModel copyWith({
    int? id,
    DateTime? startTime,
    DateTime? endTime,
    int? durationMinutes,
    int? plannedDurationMinutes,
    int? breakDurationMinutes,
    String? status,
    double? focusScore,
    int? distractionCount,
    int? appSwitchCount,
    DateTime? createdAt,
  }) {
    return StudySessionModel(
      id: id ?? this.id,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      plannedDurationMinutes: plannedDurationMinutes ?? this.plannedDurationMinutes,
      breakDurationMinutes: breakDurationMinutes ?? this.breakDurationMinutes,
      status: status ?? this.status,
      focusScore: focusScore ?? this.focusScore,
      distractionCount: distractionCount ?? this.distractionCount,
      appSwitchCount: appSwitchCount ?? this.appSwitchCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

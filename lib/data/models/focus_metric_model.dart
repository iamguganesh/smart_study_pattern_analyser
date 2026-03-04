class FocusMetricModel {
  final int? id;
  final DateTime date;
  final int totalStudyMinutes;
  final int totalBreakMinutes;
  final double focusIndex;
  final int distractionCount;
  final int appSwitchCount;
  final int sessionCount;
  final double? anomalyScore;
  final double? lstmPrediction;
  final DateTime createdAt;

  FocusMetricModel({
    this.id,
    required this.date,
    this.totalStudyMinutes = 0,
    this.totalBreakMinutes = 0,
    this.focusIndex = 0.0,
    this.distractionCount = 0,
    this.appSwitchCount = 0,
    this.sessionCount = 0,
    this.anomalyScore,
    this.lstmPrediction,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': _formatDate(date),
      'total_study_minutes': totalStudyMinutes,
      'total_break_minutes': totalBreakMinutes,
      'focus_index': focusIndex,
      'distraction_count': distractionCount,
      'app_switch_count': appSwitchCount,
      'session_count': sessionCount,
      'anomaly_score': anomalyScore,
      'lstm_prediction': lstmPrediction,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory FocusMetricModel.fromMap(Map<String, dynamic> map) {
    return FocusMetricModel(
      id: map['id'] as int?,
      date: DateTime.parse(map['date'] as String),
      totalStudyMinutes: map['total_study_minutes'] as int? ?? 0,
      totalBreakMinutes: map['total_break_minutes'] as int? ?? 0,
      focusIndex: (map['focus_index'] as num?)?.toDouble() ?? 0.0,
      distractionCount: map['distraction_count'] as int? ?? 0,
      appSwitchCount: map['app_switch_count'] as int? ?? 0,
      sessionCount: map['session_count'] as int? ?? 0,
      anomalyScore: (map['anomaly_score'] as num?)?.toDouble(),
      lstmPrediction: (map['lstm_prediction'] as num?)?.toDouble(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  FocusMetricModel copyWith({
    int? id,
    DateTime? date,
    int? totalStudyMinutes,
    int? totalBreakMinutes,
    double? focusIndex,
    int? distractionCount,
    int? appSwitchCount,
    int? sessionCount,
    double? anomalyScore,
    double? lstmPrediction,
    DateTime? createdAt,
  }) {
    return FocusMetricModel(
      id: id ?? this.id,
      date: date ?? this.date,
      totalStudyMinutes: totalStudyMinutes ?? this.totalStudyMinutes,
      totalBreakMinutes: totalBreakMinutes ?? this.totalBreakMinutes,
      focusIndex: focusIndex ?? this.focusIndex,
      distractionCount: distractionCount ?? this.distractionCount,
      appSwitchCount: appSwitchCount ?? this.appSwitchCount,
      sessionCount: sessionCount ?? this.sessionCount,
      anomalyScore: anomalyScore ?? this.anomalyScore,
      lstmPrediction: lstmPrediction ?? this.lstmPrediction,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

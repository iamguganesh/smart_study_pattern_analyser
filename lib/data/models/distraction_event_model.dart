/// Model for individual distraction events during study sessions
class DistractionEventModel {
  final int? id;
  final int sessionId;
  final String appName;
  final DateTime timestamp;
  final int durationSeconds;

  DistractionEventModel({
    this.id,
    required this.sessionId,
    required this.appName,
    required this.timestamp,
    this.durationSeconds = 0,
  });

  /// Create from database map
  factory DistractionEventModel.fromMap(Map<String, dynamic> map) {
    return DistractionEventModel(
      id: map['id'] as int?,
      sessionId: map['session_id'] as int,
      appName: map['app_name'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      durationSeconds: map['duration_seconds'] as int? ?? 0,
    );
  }

  /// Convert to database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'app_name': appName,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'duration_seconds': durationSeconds,
    };
  }

  /// Create a copy with updated fields
  DistractionEventModel copyWith({
    int? id,
    int? sessionId,
    String? appName,
    DateTime? timestamp,
    int? durationSeconds,
  }) {
    return DistractionEventModel(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      appName: appName ?? this.appName,
      timestamp: timestamp ?? this.timestamp,
      durationSeconds: durationSeconds ?? this.durationSeconds,
    );
  }

  @override
  String toString() {
    return 'DistractionEvent{id: $id, sessionId: $sessionId, appName: $appName, timestamp: $timestamp}';
  }
}

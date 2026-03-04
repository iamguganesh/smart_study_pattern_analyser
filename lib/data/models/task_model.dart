class TaskModel {
  final int? id;
  final String title;
  final String? description;
  final bool isCompleted;
  final int points;
  final DateTime createdAt;
  final DateTime? completedAt;
  final int? sessionId;

  TaskModel({
    this.id,
    required this.title,
    this.description,
    this.isCompleted = false,
    this.points = 10,
    required this.createdAt,
    this.completedAt,
    this.sessionId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'is_completed': isCompleted ? 1 : 0,
      'points': points,
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'session_id': sessionId,
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String?,
      isCompleted: (map['is_completed'] as int) == 1,
      points: map['points'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
      sessionId: map['session_id'] as int?,
    );
  }

  TaskModel copyWith({
    int? id,
    String? title,
    String? description,
    bool? isCompleted,
    int? points,
    DateTime? createdAt,
    DateTime? completedAt,
    int? sessionId,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      points: points ?? this.points,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      sessionId: sessionId ?? this.sessionId,
    );
  }
}

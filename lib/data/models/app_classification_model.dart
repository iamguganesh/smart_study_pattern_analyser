class AppClassificationModel {
  final int? id;
  final String packageName;
  final String? appName;
  final String category; // 'study', 'distraction', 'neutral', 'break'
  final bool isAutoDetected;
  final DateTime? lastUsed;
  final int usageCount;
  final DateTime createdAt;

  AppClassificationModel({
    this.id,
    required this.packageName,
    this.appName,
    required this.category,
    this.isAutoDetected = true,
    this.lastUsed,
    this.usageCount = 0,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'package_name': packageName,
      'app_name': appName,
      'category': category,
      'is_auto_detected': isAutoDetected ? 1 : 0,
      'last_used': lastUsed?.millisecondsSinceEpoch,
      'usage_count': usageCount,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory AppClassificationModel.fromMap(Map<String, dynamic> map) {
    return AppClassificationModel(
      id: map['id'] as int?,
      packageName: map['package_name'] as String,
      appName: map['app_name'] as String?,
      category: map['category'] as String,
      isAutoDetected: (map['is_auto_detected'] as int?) == 1,
      lastUsed: map['last_used'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['last_used'] as int)
          : null,
      usageCount: map['usage_count'] as int? ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  AppClassificationModel copyWith({
    int? id,
    String? packageName,
    String? appName,
    String? category,
    bool? isAutoDetected,
    DateTime? lastUsed,
    int? usageCount,
    DateTime? createdAt,
  }) {
    return AppClassificationModel(
      id: id ?? this.id,
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      category: category ?? this.category,
      isAutoDetected: isAutoDetected ?? this.isAutoDetected,
      lastUsed: lastUsed ?? this.lastUsed,
      usageCount: usageCount ?? this.usageCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

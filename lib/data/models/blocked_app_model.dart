class BlockedAppModel {
  final int? id;
  final String packageName;
  final String appName;
  final String? iconPath;
  final bool isBlocked;
  final String? category;
  final DateTime createdAt;

  BlockedAppModel({
    this.id,
    required this.packageName,
    required this.appName,
    this.iconPath,
    this.isBlocked = true,
    this.category,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'package_name': packageName,
      'app_name': appName,
      'icon_path': iconPath,
      'is_blocked': isBlocked ? 1 : 0,
      'category': category,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory BlockedAppModel.fromMap(Map<String, dynamic> map) {
    return BlockedAppModel(
      id: map['id'] as int?,
      packageName: map['package_name'] as String,
      appName: map['app_name'] as String,
      iconPath: map['icon_path'] as String?,
      isBlocked: (map['is_blocked'] as int) == 1,
      category: map['category'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  BlockedAppModel copyWith({
    int? id,
    String? packageName,
    String? appName,
    String? iconPath,
    bool? isBlocked,
    String? category,
    DateTime? createdAt,
  }) {
    return BlockedAppModel(
      id: id ?? this.id,
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      iconPath: iconPath ?? this.iconPath,
      isBlocked: isBlocked ?? this.isBlocked,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'BlockedAppModel(id: $id, appName: $appName, packageName: $packageName, isBlocked: $isBlocked, category: $category)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BlockedAppModel &&
        other.id == id &&
        other.packageName == packageName &&
        other.appName == appName &&
        other.iconPath == iconPath &&
        other.isBlocked == isBlocked &&
        other.category == category;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        packageName.hashCode ^
        appName.hashCode ^
        iconPath.hashCode ^
        isBlocked.hashCode ^
        category.hashCode;
  }
}

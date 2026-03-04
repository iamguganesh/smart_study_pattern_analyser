class AllowedAppModel {
  final int? id;
  final String appName;
  final String packageName;
  final String? executablePath;
  final bool isAllowed;
  final DateTime createdAt;

  AllowedAppModel({
    this.id,
    required this.appName,
    required this.packageName,
    this.executablePath,
    this.isAllowed = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'app_name': appName,
      'package_name': packageName,
      'executable_path': executablePath,
      'is_allowed': isAllowed ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory AllowedAppModel.fromMap(Map<String, dynamic> map) {
    return AllowedAppModel(
      id: map['id'] as int?,
      appName: map['app_name'] as String,
      packageName: map['package_name'] as String,
      executablePath: map['executable_path'] as String?,
      isAllowed: (map['is_allowed'] as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  AllowedAppModel copyWith({
    int? id,
    String? appName,
    String? packageName,
    String? executablePath,
    bool? isAllowed,
    DateTime? createdAt,
  }) {
    return AllowedAppModel(
      id: id ?? this.id,
      appName: appName ?? this.appName,
      packageName: packageName ?? this.packageName,
      executablePath: executablePath ?? this.executablePath,
      isAllowed: isAllowed ?? this.isAllowed,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'AllowedAppModel(id: $id, appName: $appName, packageName: $packageName, isAllowed: $isAllowed)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AllowedAppModel &&
        other.id == id &&
        other.appName == appName &&
        other.packageName == packageName &&
        other.executablePath == executablePath &&
        other.isAllowed == isAllowed;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        appName.hashCode ^
        packageName.hashCode ^
        executablePath.hashCode ^
        isAllowed.hashCode;
  }
}

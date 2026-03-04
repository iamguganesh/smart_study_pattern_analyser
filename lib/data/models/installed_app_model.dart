import 'dart:typed_data';

class InstalledAppModel {
  final String packageName;
  final String appName;
  final Uint8List? iconBytes;
  final bool isSystemApp;

  InstalledAppModel({
    required this.packageName,
    required this.appName,
    this.iconBytes,
    this.isSystemApp = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'packageName': packageName,
      'appName': appName,
      'iconBytes': iconBytes,
      'isSystemApp': isSystemApp,
    };
  }

  factory InstalledAppModel.fromMap(Map<String, dynamic> map) {
    return InstalledAppModel(
      packageName: map['packageName'] as String,
      appName: map['appName'] as String,
      iconBytes: map['iconBytes'] as Uint8List?,
      isSystemApp: (map['isSystemApp'] as bool?) ?? false,
    );
  }

  @override
  String toString() {
    return 'InstalledAppModel(appName: $appName, packageName: $packageName, isSystemApp: $isSystemApp)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is InstalledAppModel &&
        other.packageName == packageName &&
        other.appName == appName &&
        other.isSystemApp == isSystemApp;
  }

  @override
  int get hashCode {
    return packageName.hashCode ^ appName.hashCode ^ isSystemApp.hashCode;
  }
}

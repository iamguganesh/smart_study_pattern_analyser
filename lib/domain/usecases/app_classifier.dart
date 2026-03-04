import '../../core/constants/app_constants.dart';
import '../../data/models/app_classification_model.dart';
import '../../data/repositories/app_classification_repository.dart';

class AppClassifier {
  final AppClassificationRepository _repository = AppClassificationRepository();

  /// Classify an app based on package name and usage patterns
  Future<String> classifyApp(String packageName, {String? appName}) async {
    // Check if app is already classified
    final existing = await _repository.getClassificationByPackage(packageName);
    if (existing != null && !existing.isAutoDetected) {
      // User has manually classified this app, respect their choice
      return existing.category;
    }

    // Auto-detect category based on keywords
    final category = _autoDetectCategory(packageName, appName);

    // Save or update classification
    final classification = AppClassificationModel(
      packageName: packageName,
      appName: appName,
      category: category,
      isAutoDetected: true,
      createdAt: DateTime.now(),
    );

    if (existing == null) {
      await _repository.createClassification(classification);
    } else {
      await _repository.updateClassification(classification.copyWith(id: existing.id));
    }

    return category;
  }

  String _autoDetectCategory(String packageName, String? appName) {
    final lowerPackage = packageName.toLowerCase();
    final lowerName = appName?.toLowerCase() ?? '';

    // Check for study app keywords
    for (final keyword in AppConstants.studyAppKeywords) {
      if (lowerPackage.contains(keyword) || lowerName.contains(keyword)) {
        return 'study';
      }
    }

    // Check for distraction app keywords
    for (final keyword in AppConstants.distractionAppKeywords) {
      if (lowerPackage.contains(keyword) || lowerName.contains(keyword)) {
        return 'distraction';
      }
    }

    // Default to neutral
    return 'neutral';
  }

  /// Manually classify an app (user override)
  Future<void> manuallyClassifyApp({
    required String packageName,
    required String category,
    String? appName,
  }) async {
    final existing = await _repository.getClassificationByPackage(packageName);

    final classification = AppClassificationModel(
      id: existing?.id,
      packageName: packageName,
      appName: appName ?? existing?.appName,
      category: category,
      isAutoDetected: false,
      usageCount: existing?.usageCount ?? 0,
      lastUsed: existing?.lastUsed,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );

    if (existing == null) {
      await _repository.createClassification(classification);
    } else {
      await _repository.updateClassification(classification);
    }
  }

  /// Get all classified apps
  Future<List<AppClassificationModel>> getAllClassifications() async {
    return await _repository.getAllClassifications();
  }

  /// Get apps by category
  Future<List<AppClassificationModel>> getAppsByCategory(String category) async {
    return await _repository.getClassificationsByCategory(category);
  }

  /// Update usage count for an app
  Future<void> incrementUsageCount(String packageName) async {
    final classification = await _repository.getClassificationByPackage(packageName);
    if (classification != null) {
      await _repository.updateClassification(
        classification.copyWith(
          usageCount: classification.usageCount + 1,
          lastUsed: DateTime.now(),
        ),
      );
    }
  }
}

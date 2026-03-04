/// App categories for classification
enum AppCategory {
  social,
  games,
  entertainment,
  productivity,
  communication,
  education,
  utilities,
  other;

  String get displayName {
    switch (this) {
      case AppCategory.social:
        return 'Social Media';
      case AppCategory.games:
        return 'Games';
      case AppCategory.entertainment:
        return 'Entertainment';
      case AppCategory.productivity:
        return 'Productivity';
      case AppCategory.communication:
        return 'Communication';
      case AppCategory.education:
        return 'Education';
      case AppCategory.utilities:
        return 'Utilities';
      case AppCategory.other:
        return 'Other';
    }
  }
}

/// Categorizes apps based on package name and app name patterns
class AppCategorizer {
  /// Social media app patterns
  static const List<String> _socialPatterns = [
    'facebook',
    'instagram',
    'twitter',
    'tiktok',
    'snapchat',
    'linkedin',
    'reddit',
    'pinterest',
    'tumblr',
    'whatsapp',
    'telegram',
    'discord',
  ];

  /// Gaming app patterns
  static const List<String> _gamePatterns = [
    'game',
    'gaming',
    'play',
    'pubg',
    'fortnite',
    'minecraft',
    'roblox',
    'clash',
    'candy',
    'angry',
    'subway',
    'temple',
  ];

  /// Entertainment app patterns
  static const List<String> _entertainmentPatterns = [
    'youtube',
    'netflix',
    'hulu',
    'disney',
    'spotify',
    'music',
    'video',
    'stream',
    'twitch',
    'prime',
    'hbo',
  ];

  /// Productivity app patterns
  static const List<String> _productivityPatterns = [
    'docs',
    'document',
    'office',
    'word',
    'excel',
    'powerpoint',
    'sheets',
    'slides',
    'notion',
    'evernote',
    'onenote',
    'trello',
    'asana',
    'slack',
    'zoom',
    'teams',
    'calendar',
  ];

  /// Communication app patterns
  static const List<String> _communicationPatterns = [
    'messenger',
    'whatsapp',
    'telegram',
    'signal',
    'viber',
    'skype',
    'hangouts',
    'meet',
    'facetime',
  ];

  /// Education app patterns
  static const List<String> _educationPatterns = [
    'edu',
    'learn',
    'study',
    'classroom',
    'canvas',
    'moodle',
    'coursera',
    'udemy',
    'khan',
    'duolingo',
    'quizlet',
  ];

  /// Utilities app patterns
  static const List<String> _utilityPatterns = [
    'calculator',
    'clock',
    'weather',
    'maps',
    'camera',
    'gallery',
    'files',
    'settings',
  ];

  /// Categorize an app based on its package name and app name
  static AppCategory categorize({
    required String packageName,
    required String appName,
  }) {
    final searchText = '${packageName.toLowerCase()} ${appName.toLowerCase()}';

    // Check social media
    if (_containsAny(searchText, _socialPatterns)) {
      return AppCategory.social;
    }

    // Check games
    if (_containsAny(searchText, _gamePatterns)) {
      return AppCategory.games;
    }

    // Check entertainment
    if (_containsAny(searchText, _entertainmentPatterns)) {
      return AppCategory.entertainment;
    }

    // Check productivity
    if (_containsAny(searchText, _productivityPatterns)) {
      return AppCategory.productivity;
    }

    // Check communication
    if (_containsAny(searchText, _communicationPatterns)) {
      return AppCategory.communication;
    }

    // Check education
    if (_containsAny(searchText, _educationPatterns)) {
      return AppCategory.education;
    }

    // Check utilities
    if (_containsAny(searchText, _utilityPatterns)) {
      return AppCategory.utilities;
    }

    return AppCategory.other;
  }

  /// Check if text contains any of the patterns
  static bool _containsAny(String text, List<String> patterns) {
    return patterns.any((pattern) => text.contains(pattern));
  }

  /// Get all apps in a specific category from a list
  static List<T> filterByCategory<T>({
    required List<T> apps,
    required AppCategory category,
    required String Function(T) getPackageName,
    required String Function(T) getAppName,
  }) {
    return apps.where((app) {
      final appCategory = categorize(
        packageName: getPackageName(app),
        appName: getAppName(app),
      );
      return appCategory == category;
    }).toList();
  }

  /// Get category distribution from a list of apps
  static Map<AppCategory, int> getCategoryDistribution<T>({
    required List<T> apps,
    required String Function(T) getPackageName,
    required String Function(T) getAppName,
  }) {
    final Map<AppCategory, int> distribution = {};

    for (final app in apps) {
      final category = categorize(
        packageName: getPackageName(app),
        appName: getAppName(app),
      );
      distribution[category] = (distribution[category] ?? 0) + 1;
    }

    return distribution;
  }
}

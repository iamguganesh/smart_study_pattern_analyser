import 'dart:math';

/// Mock data provider for desktop platforms
/// Provides realistic sample data for testing and UI development
class MockUsageData {
  final Random _random = Random();
  
  /// Mock app data with realistic study and distraction apps
  final List<Map<String, String>> _mockApps = [
    // Study Apps - Windows Desktop
    {'packageName': 'Code', 'appName': 'Visual Studio Code'},
    {'packageName': 'Notion', 'appName': 'Notion'},
    {'packageName': 'ONENOTE', 'appName': 'Microsoft OneNote'},
    {'packageName': 'AcroRd32', 'appName': 'Adobe Acrobat Reader'},
    {'packageName': 'WINWORD', 'appName': 'Microsoft Word'},
    {'packageName': 'EXCEL', 'appName': 'Microsoft Excel'},
    {'packageName': 'Obsidian', 'appName': 'Obsidian'},
    {'packageName': 'Anki', 'appName': 'Anki'},
    {'packageName': 'Zotero', 'appName': 'Zotero'},
    {'packageName': 'jupyter-notebook', 'appName': 'Jupyter Notebook'},
    
    // Development Tools
    {'packageName': 'devenv', 'appName': 'Visual Studio'},
    {'packageName': 'pycharm64', 'appName': 'PyCharm'},
    {'packageName': 'idea64', 'appName': 'IntelliJ IDEA'},
    
    // Browsers (can be study or distraction)
    {'packageName': 'chrome', 'appName': 'Google Chrome'},
    {'packageName': 'msedge', 'appName': 'Microsoft Edge'},
    {'packageName': 'firefox', 'appName': 'Firefox'},
    
    // Distraction Apps
    {'packageName': 'Discord', 'appName': 'Discord'},
    {'packageName': 'Spotify', 'appName': 'Spotify'},
    {'packageName': 'Steam', 'appName': 'Steam'},
    {'packageName': 'Telegram', 'appName': 'Telegram'},
    {'packageName': 'WhatsApp', 'appName': 'WhatsApp'},
    {'packageName': 'Slack', 'appName': 'Slack'},
  ];

  /// Get current foreground app (randomly selected)
  String getCurrentForegroundApp() {
    final app = _mockApps[_random.nextInt(_mockApps.length)];
    return app['packageName']!;
  }

  /// Get usage stats for a time range with realistic data
  List<Map<String, dynamic>> getUsageStats({
    required DateTime startTime,
    required DateTime endTime,
  }) {
    final duration = endTime.difference(startTime);
    final hours = duration.inHours;
    
    // Generate usage data for 8-12 random apps
    final numApps = 8 + _random.nextInt(5);
    final selectedApps = List.from(_mockApps)..shuffle(_random);
    
    return selectedApps.take(numApps).map((app) {
      // Study apps get more time (30min - 3hrs)
      // Distraction apps get less time (5min - 1hr)
      final isStudyApp = _isStudyApp(app['packageName']!);
      final minMinutes = isStudyApp ? 30 : 5;
      final maxMinutes = isStudyApp ? 180 : 60;
      
      final totalMinutes = minMinutes + _random.nextInt(maxMinutes - minMinutes);
      final totalTimeMs = totalMinutes * 60 * 1000;
      
      return {
        'packageName': app['packageName'],
        'appName': app['appName'],
        'totalTimeInForeground': totalTimeMs,
      };
    }).toList();
  }

  /// Get app name from package name
  String? getAppName(String packageName) {
    try {
      return _mockApps.firstWhere(
        (app) => app['packageName'] == packageName,
      )['appName'];
    } catch (e) {
      return packageName.split('.').last;
    }
  }

  /// Get list of all installed apps
  List<Map<String, dynamic>> getInstalledApps() {
    return _mockApps.map((app) => {
      'packageName': app['packageName']!,
      'appName': app['appName']!,
    }).toList();
  }

  /// Check if an app is a study-related app
  bool _isStudyApp(String packageName) {
    final studyKeywords = [
      'code', 'notion', 'onenote', 'acro', 'word', 'excel', 
      'obsidian', 'anki', 'zotero', 'jupyter', 'devenv',
      'pycharm', 'idea', 'studio', 'book', 'study', 
      'learn', 'education', 'reader'
    ];
    
    return studyKeywords.any((keyword) => 
      packageName.toLowerCase().contains(keyword)
    );
  }
}

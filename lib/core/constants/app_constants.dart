class AppConstants {
  // Study Session Defaults
  static const int defaultStudyDurationMinutes = 50;
  static const int defaultBreakDurationMinutes = 5;
  static const int usageStatsPollingIntervalSeconds = 5;
  
  // Focus Index Weights
  static const double studyDurationWeight = 0.30;
  static const double appSwitchWeight = 0.25;
  static const double anomalyScoreWeight = 0.20;
  static const double lstmPredictionWeight = 0.25;
  
  // ML Model Paths
  static const String isolationForestModelPath = 'assets/models/isolation_forest.tflite';
  static const String lstmAttentionModelPath = 'assets/models/lstm_attention.tflite';
  
  // Database
  static const String databaseName = 'focusmind.db';
  static const int databaseVersion = 7;
  
  // Notification Channels
  static const String distractionChannelId = 'distraction_warnings';
  static const String distractionChannelName = 'Distraction Warnings';
  static const String reminderChannelId = 'study_reminders';
  static const String reminderChannelName = 'Study Reminders';
  static const String motivationChannelId = 'motivation';
  static const String motivationChannelName = 'Motivation';
  
  // App Classification Keywords
  static const List<String> studyAppKeywords = [
    'notes', 'docs', 'document', 'pdf', 'reader', 'book',
    'edu', 'learn', 'study', 'classroom', 'canvas', 'moodle',
    'notion', 'evernote', 'onenote', 'google.drive', 'dropbox',
  ];
  
  static const List<String> distractionAppKeywords = [
    'instagram', 'facebook', 'twitter', 'tiktok', 'snapchat',
    'youtube', 'netflix', 'game', 'gaming', 'reddit', 'whatsapp',
  ];
  
  // Analytics
  static const int focusIndexMin = 0;
  static const int focusIndexMax = 100;
  static const int weeklyTrendDays = 7;
  static const int monthlyTrendDays = 30;
}

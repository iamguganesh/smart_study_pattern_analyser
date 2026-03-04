import '../repositories/app_usage_repository.dart';
import '../repositories/focus_metric_repository.dart';
import '../repositories/usage_intent_repository.dart';
import '../models/app_usage_context.dart';
import 'usage_context_analyzer.dart';

class BehaviorAnalyzer {
  final AppUsageRepository _appUsageRepo = AppUsageRepository();
  final FocusMetricRepository _focusRepo = FocusMetricRepository();
  final UsageIntentRepository _intentRepo = UsageIntentRepository();
  final UsageContextAnalyzer _contextAnalyzer = UsageContextAnalyzer();

  /// Analyze if user is spending too much time on distracting apps
  /// NOW WITH SMART CONTEXT DETECTION - Won't disturb productive study!
  Future<DistractionAnalysis?> analyzeDistractionUsage() async {
    final today = DateTime.now();
    final todayStr = _formatDate(today);
    
    // Get today's app usage
    final usageList = await _appUsageRepo.getUsageByDate(todayStr);
    
    // Potentially distracting app categories
    const potentiallyDistractingApps = [
      'youtube',
      'instagram',
      'facebook',
      'tiktok',
      'twitter',
      'reddit',
      'netflix',
      'game',
      'gaming',
    ];
    
    int confirmedDistractionMinutes = 0;
    String? topDistractionApp;
    int topDistractionTime = 0;
    final List<AppUsageContext> needsConfirmation = [];
    
    for (final usage in usageList) {
      final appName = (usage.appName ?? usage.packageName).toLowerCase();
      final usageMinutes = (usage.durationSeconds ?? 0) ~/ 60;
      
      // Check if app is potentially distracting
      if (potentiallyDistractingApps.any((app) => appName.contains(app))) {
        // SMART DETECTION: Analyze context before assuming distraction
        final analysis = await _contextAnalyzer.analyzeUsage(usage);
        
        if (analysis.needsUserConfirmation) {
          // Low confidence - need to ask user (but don't count as distraction yet)
          final context = await _contextAnalyzer.buildContext(usage);
          needsConfirmation.add(context);
        } else if (analysis.suggestedIntent == UsageIntent.distraction) {
          // High confidence distraction
          confirmedDistractionMinutes += usageMinutes;
          
          if (usageMinutes > topDistractionTime) {
            topDistractionTime = usageMinutes;
            topDistractionApp = usage.appName ?? usage.packageName;
          }
        }
        // If suggestedIntent is 'study' or 'break_time', DON'T count as distraction
        // This prevents disturbing productive study!
      }
    }
    
    // Only trigger if >30 minutes of CONFIRMED distraction
    // (Not counting uncertain usage that might be productive)
    if (confirmedDistractionMinutes > 30) {
      return DistractionAnalysis(
        totalMinutes: confirmedDistractionMinutes,
        topApp: topDistractionApp ?? 'distracting apps',
        topAppMinutes: topDistractionTime,
        needsConfirmation: needsConfirmation,
      );
    }
    
    // If we have uncertain usage but not enough confirmed distraction,
    // return analysis with confirmation needed
    if (needsConfirmation.isNotEmpty && confirmedDistractionMinutes > 15) {
      return DistractionAnalysis(
        totalMinutes: confirmedDistractionMinutes,
        topApp: topDistractionApp ?? 'apps',
        topAppMinutes: topDistractionTime,
        needsConfirmation: needsConfirmation,
      );
    }
    
    return null;
  }

  /// Analyze daily study time
  Future<StudyTimeAnalysis> analyzeStudyTime() async {
    final today = DateTime.now();
    final metric = await _focusRepo.getMetricByDate(today);
    
    final studyMinutes = metric?.totalStudyMinutes ?? 0;
    final isLow = studyMinutes < 60; // Less than 1 hour
    
    return StudyTimeAnalysis(
      totalMinutes: studyMinutes,
      isLow: isLow,
    );
  }

  /// Check study streak
  Future<StreakAnalysis> analyzeStreak() async {
    int streak = 0;
    final today = DateTime.now();
    
    // Check backwards from today
    for (int i = 0; i < 30; i++) {
      final date = today.subtract(Duration(days: i));
      final metric = await _focusRepo.getMetricByDate(date);
      
      if (metric != null && metric.totalStudyMinutes > 0) {
        streak++;
      } else {
        break; // Streak broken
      }
    }
    
    return StreakAnalysis(
      days: streak,
      isSignificant: streak >= 3,
    );
  }

  /// Check if user needs a break
  Future<bool> needsBreak() async {
    final today = DateTime.now();
    final metric = await _focusRepo.getMetricByDate(today);
    
    if (metric == null) return false;
    
    // Check if continuous study >90 minutes
    // This is simplified - in production, track session duration
    return metric.totalStudyMinutes > 90;
  }

  /// Check if it's evening and study time is low
  bool isEveningLowStudy(int studyMinutes) {
    final now = DateTime.now();
    final hour = now.hour;
    
    // Evening: 6 PM - 8 PM
    final isEvening = hour >= 18 && hour < 20;
    final isLowStudy = studyMinutes < 60;
    
    return isEvening && isLowStudy;
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

class DistractionAnalysis {
  final int totalMinutes;
  final String topApp;
  final int topAppMinutes;
  final List<AppUsageContext> needsConfirmation;

  DistractionAnalysis({
    required this.totalMinutes,
    required this.topApp,
    required this.topAppMinutes,
    this.needsConfirmation = const [],
  });
  
  bool get hasUncertainUsage => needsConfirmation.isNotEmpty;
}

class StudyTimeAnalysis {
  final int totalMinutes;
  final bool isLow;

  StudyTimeAnalysis({
    required this.totalMinutes,
    required this.isLow,
  });
}

class StreakAnalysis {
  final int days;
  final bool isSignificant;

  StreakAnalysis({
    required this.days,
    required this.isSignificant,
  });
}

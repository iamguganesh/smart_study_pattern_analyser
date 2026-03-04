import '../models/app_usage_model.dart';
import '../models/app_usage_context.dart';
import '../repositories/app_usage_repository.dart';
import '../repositories/study_session_repository.dart';

class UsageContextAnalyzer {
  final AppUsageRepository _appUsageRepo = AppUsageRepository();
  final StudySessionRepository _sessionRepo = StudySessionRepository();

  /// Analyze app usage context to determine if it's productive or distracting
  Future<UsageAnalysis> analyzeUsage(AppUsageModel usage) async {
    final context = await buildContext(usage);
    
    // Multi-factor analysis
    final factors = await _analyzeFactors(context);
    
    // Calculate overall confidence and intent
    final result = _determineIntent(context, factors);
    
    return result;
  }

  /// Build usage context from app usage model
  Future<AppUsageContext> buildContext(AppUsageModel usage) async {
    final duringStudy = await _isDuringActiveStudySession(usage.startTime);
    final openCount = await _getOpenCountLastHour(
      usage.packageName,
      usage.startTime,
    );

    return AppUsageContext(
      packageName: usage.packageName,
      appName: usage.appName,
      startTime: usage.startTime,
      durationSeconds: usage.durationSeconds ?? 0,
      duringStudySession: duringStudy,
      openCountLastHour: openCount,
    );
  }

  /// Analyze multiple factors to determine intent
  Future<Map<String, double>> _analyzeFactors(AppUsageContext context) async {
    final factors = <String, double>{};

    // Factor 1: Duration (0 = productive, 1 = distraction)
    if (context.isShortBurst) {
      factors['duration'] = 0.2; // Short burst = likely productive
    } else if (context.isLongSession) {
      factors['duration'] = 0.9; // Long session = likely distraction
    } else {
      factors['duration'] = 0.5; // Medium duration = uncertain
    }

    // Factor 2: Frequency
    if (context.openCountLastHour <= 2) {
      factors['frequency'] = 0.2; // Low frequency = productive
    } else if (context.isFrequentUsage) {
      factors['frequency'] = 0.9; // High frequency = distraction
    } else {
      factors['frequency'] = 0.5;
    }

    // Factor 3: Study session context
    if (context.duringStudySession) {
      factors['context'] = 0.3; // During study = more likely productive
    } else {
      factors['context'] = 0.7; // Outside study = more likely distraction
    }

    // Factor 4: Time of day
    if (context.isDuringStudyHours) {
      factors['time'] = 0.4; // Study hours = more likely productive
    } else {
      factors['time'] = 0.8; // Late night = likely distraction
    }

    return factors;
  }

  /// Determine intent based on factors
  UsageAnalysis _determineIntent(
    AppUsageContext context,
    Map<String, double> factors,
  ) {
    // Calculate weighted average (0 = productive, 1 = distraction)
    final score = (factors['duration']! * 0.35) +
        (factors['frequency']! * 0.25) +
        (factors['context']! * 0.25) +
        (factors['time']! * 0.15);

    // Determine confidence
    final confidence = _calculateConfidence(factors);

    // Build reason string
    final reason = _buildReason(context, factors);

    // If low confidence, ask user
    if (confidence < 0.7) {
      return UsageAnalysis(
        needsUserConfirmation: true,
        suggestedIntent: null,
        confidence: confidence,
        reason: reason,
      );
    }

    // High confidence prediction
    UsageIntent intent;
    if (score < 0.4) {
      intent = UsageIntent.study;
    } else if (score > 0.6) {
      intent = UsageIntent.distraction;
    } else {
      intent = UsageIntent.break_time;
    }

    return UsageAnalysis(
      needsUserConfirmation: false,
      suggestedIntent: intent,
      confidence: confidence,
      reason: reason,
    );
  }

  /// Calculate confidence based on factor agreement
  double _calculateConfidence(Map<String, double> factors) {
    final values = factors.values.toList();
    
    // Calculate standard deviation (low = high agreement = high confidence)
    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance = values.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) / values.length;
    final stdDev = variance.sqrt();
    
    // Convert to confidence (0-1)
    // Low std dev = high confidence
    final confidence = 1.0 - (stdDev * 2).clamp(0.0, 1.0);
    
    return confidence;
  }

  /// Build human-readable reason
  String _buildReason(AppUsageContext context, Map<String, double> factors) {
    final reasons = <String>[];

    if (context.isShortBurst) {
      reasons.add('short burst (${context.durationMinutes} min)');
    } else if (context.isLongSession) {
      reasons.add('long session (${context.durationMinutes} min)');
    }

    if (context.isFrequentUsage) {
      reasons.add('opened ${context.openCountLastHour} times/hour');
    }

    if (context.duringStudySession) {
      reasons.add('during study session');
    }

    if (!context.isDuringStudyHours) {
      reasons.add('${context.timeOfDayCategory} hours');
    }

    return reasons.join(', ');
  }

  /// Check if usage occurred during an active study session
  Future<bool> _isDuringActiveStudySession(DateTime time) async {
    try {
      final sessions = await _sessionRepo.getSessionsByDateRange(
        time.subtract(const Duration(hours: 2)),
        time.add(const Duration(hours: 2)),
      );

      for (final session in sessions) {
        if (session.endTime == null) {
          // Active session
          if (time.isAfter(session.startTime)) {
            return true;
          }
        } else {
          // Completed session
          if (time.isAfter(session.startTime) && time.isBefore(session.endTime!)) {
            return true;
          }
        }
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get number of times app was opened in the last hour
  Future<int> _getOpenCountLastHour(String packageName, DateTime time) async {
    try {
      final oneHourAgo = time.subtract(const Duration(hours: 1));
      final usageList = await _appUsageRepo.getAppUsageByDateRange(
        oneHourAgo,
        time,
      );

      return usageList.where((u) => u.packageName == packageName).length;
    } catch (e) {
      return 0;
    }
  }
}

// Extension to add sqrt to double
extension DoubleExtension on double {
  double sqrt() {
    if (this < 0) return 0;
    double x = this;
    double y = 1;
    double e = 0.000001;
    while (x - y > e) {
      x = (x + y) / 2;
      y = this / x;
    }
    return x;
  }
}

import '../../core/constants/app_constants.dart';

class FocusIndexCalculator {
  /// Calculate Focus Index (0-100) based on multiple factors
  /// 
  /// Weights:
  /// - Study duration: 30%
  /// - App switch frequency: 25%
  /// - Anomaly score: 20%
  /// - LSTM prediction: 25%
  double calculateFocusIndex({
    required int studyDurationMinutes,
    required int plannedDurationMinutes,
    required int appSwitchCount,
    required int distractionCount,
    double? anomalyScore,
    double? lstmPrediction,
  }) {
    // 1. Study Duration Score (0-100)
    final durationScore = _calculateDurationScore(
      studyDurationMinutes,
      plannedDurationMinutes,
    );

    // 2. App Switch Score (0-100)
    final switchScore = _calculateSwitchScore(
      appSwitchCount,
      studyDurationMinutes,
    );

    // 3. Anomaly Score (0-100)
    // Lower anomaly score is better, so invert it
    final anomalyScoreNormalized = anomalyScore != null
        ? (1.0 - anomalyScore.clamp(0.0, 1.0)) * 100
        : 50.0; // Default to neutral if not available

    // 4. LSTM Prediction Score (0-100)
    final lstmScore = lstmPrediction != null
        ? lstmPrediction.clamp(0.0, 100.0)
        : 50.0; // Default to neutral if not available

    // Weighted combination
    final focusIndex = (durationScore * AppConstants.studyDurationWeight) +
        (switchScore * AppConstants.appSwitchWeight) +
        (anomalyScoreNormalized * AppConstants.anomalyScoreWeight) +
        (lstmScore * AppConstants.lstmPredictionWeight);

    return focusIndex.clamp(
      AppConstants.focusIndexMin.toDouble(),
      AppConstants.focusIndexMax.toDouble(),
    );
  }

  double _calculateDurationScore(int actual, int planned) {
    if (planned == 0) return 0.0;
    
    // Score based on how close to planned duration
    final ratio = actual / planned;
    
    if (ratio >= 0.9) {
      // 90-100% of planned duration = excellent
      return 100.0;
    } else if (ratio >= 0.7) {
      // 70-90% = good
      return 70.0 + (ratio - 0.7) * 150; // Scale from 70 to 100
    } else if (ratio >= 0.5) {
      // 50-70% = fair
      return 50.0 + (ratio - 0.5) * 100; // Scale from 50 to 70
    } else {
      // < 50% = poor
      return ratio * 100; // Scale from 0 to 50
    }
  }

  double _calculateSwitchScore(int switches, int durationMinutes) {
    if (durationMinutes == 0) return 100.0;
    
    // Calculate switches per minute
    final switchesPerMinute = switches / durationMinutes;
    
    // Ideal: < 0.5 switches per minute
    // Acceptable: 0.5 - 1.0 switches per minute
    // Poor: > 1.0 switches per minute
    
    if (switchesPerMinute <= 0.5) {
      return 100.0;
    } else if (switchesPerMinute <= 1.0) {
      return 100.0 - ((switchesPerMinute - 0.5) * 100);
    } else if (switchesPerMinute <= 2.0) {
      return 50.0 - ((switchesPerMinute - 1.0) * 50);
    } else {
      return 0.0;
    }
  }

  /// Get focus level description
  String getFocusLevel(double focusIndex) {
    if (focusIndex >= 80) {
      return 'Excellent';
    } else if (focusIndex >= 60) {
      return 'Good';
    } else if (focusIndex >= 40) {
      return 'Fair';
    } else if (focusIndex >= 20) {
      return 'Poor';
    } else {
      return 'Very Poor';
    }
  }

  /// Get motivational message based on focus index
  String getMotivationalMessage(double focusIndex) {
    if (focusIndex >= 80) {
      return 'Outstanding focus! Keep up the excellent work! 🌟';
    } else if (focusIndex >= 60) {
      return 'Great job! You\'re staying focused! 💪';
    } else if (focusIndex >= 40) {
      return 'Good effort! Try to minimize distractions. 📚';
    } else if (focusIndex >= 20) {
      return 'You can do better! Reduce app switching. 🎯';
    } else {
      return 'Let\'s improve! Focus on one task at a time. 🚀';
    }
  }
}

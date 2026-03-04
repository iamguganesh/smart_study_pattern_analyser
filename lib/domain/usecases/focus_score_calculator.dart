import 'dart:math';

/// Calculates focus scores based on session metrics
class FocusScoreCalculator {
  /// Calculate focus score (0-100) based on session performance
  static double calculateScore({
    required int plannedMinutes,
    required int actualMinutes,
    required int distractionCount,
    required int appSwitchCount,
  }) {
    // Base score from completion rate (0-40 points)
    double completionRate = actualMinutes / max(plannedMinutes, 1);
    double completionScore = min(completionRate * 40, 40);
    
    // Penalty for distractions (max -20 points)
    // Each distraction costs 2 points
    double distractionPenalty = min(distractionCount * 2.0, 20.0);
    
    // Penalty for excessive app switches (max -20 points)
    // Each switch costs 1 point
    double switchPenalty = min(appSwitchCount * 1.0, 20.0);
    
    // Bonus for perfect focus (max +20 points)
    double focusBonus = 0.0;
    if (distractionCount == 0 && appSwitchCount <= 2) {
      focusBonus = 20.0;
    } else if (distractionCount <= 1 && appSwitchCount <= 5) {
      focusBonus = 10.0;
    }
    
    // Calculate final score
    double finalScore = completionScore - distractionPenalty - switchPenalty + focusBonus;
    
    // Clamp between 0-100
    return max(0, min(100, finalScore));
  }
  
  /// Get score category label
  static String getScoreCategory(double score) {
    if (score >= 90) return 'Excellent';
    if (score >= 75) return 'Good';
    if (score >= 60) return 'Fair';
    if (score >= 40) return 'Needs Improvement';
    return 'Poor';
  }
  
  /// Get emoji for score
  static String getScoreEmoji(double score) {
    if (score >= 90) return '🌟';
    if (score >= 75) return '⭐';
    if (score >= 60) return '👍';
    if (score >= 40) return '💪';
    return '📚';
  }
  
  /// Get color for score (as hex string)
  static String getScoreColorHex(double score) {
    if (score >= 90) return '#4CAF50'; // Green
    if (score >= 75) return '#8BC34A'; // Light Green
    if (score >= 60) return '#FFC107'; // Amber
    if (score >= 40) return '#FF9800'; // Orange
    return '#F44336'; // Red
  }
}

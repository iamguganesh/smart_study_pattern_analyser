import 'dart:math';

/// Generates motivational messages based on user performance
class MotivationEngine {
  /// Get personalized motivational message
  static String getMotivationalMessage({
    required double currentScore,
    required double? previousScore,
    required int streak,
    required int totalSessions,
  }) {
    // First session - Welcome
    if (totalSessions == 1) {
      return "🎉 Great start! Your first study session is complete!";
    }
    
    // Check for improvement
    if (previousScore != null && currentScore > previousScore + 10) {
      return _getImprovementMessage(currentScore, previousScore);
    }
    
    // Low score - Encouragement
    if (currentScore < 50) {
      return _getLowScoreMotivation(streak);
    }
    
    // High score - Celebration
    if (currentScore >= 80) {
      return _getHighScoreMessage(currentScore, streak);
    }
    
    // Medium score - Keep going
    return _getMediumScoreMessage(currentScore, totalSessions);
  }
  
  static String _getLowScoreMotivation(int streak) {
    List<String> messages = [
      "Don't worry! Every expert was once a beginner. 💪",
      "Small steps lead to big changes. Keep going! 🌱",
      "Your effort matters more than perfection. Try again! ⭐",
      "Focus is a skill - you're building it right now! 🎯",
      "Progress, not perfection. You've got this! 🚀",
      "Each session makes you stronger. Keep pushing! 💪",
    ];
    return messages[Random().nextInt(messages.length)];
  }
  
  static String _getImprovementMessage(double current, double previous) {
    double improvement = current - previous;
    return "🚀 Amazing progress! You improved by ${improvement.toStringAsFixed(0)} points!";
  }
  
  static String _getHighScoreMessage(double score, int streak) {
    if (streak >= 7) {
      return "🔥 $streak day streak! You're unstoppable! Score: ${score.toStringAsFixed(0)}/100";
    }
    if (streak >= 3) {
      return "⭐ Excellent focus! $streak days in a row! Score: ${score.toStringAsFixed(0)}/100";
    }
    return "🌟 Outstanding! Score: ${score.toStringAsFixed(0)}/100";
  }
  
  static String _getMediumScoreMessage(double score, int totalSessions) {
    if (totalSessions >= 10) {
      return "👍 Good work! You've completed $totalSessions sessions. Keep it up!";
    }
    return "📚 Solid session! Score: ${score.toStringAsFixed(0)}/100";
  }
  
  /// Get tip based on performance
  static String getTip({
    required double score,
    required int distractionCount,
    required int appSwitchCount,
  }) {
    if (distractionCount > 5) {
      return "💡 Tip: Try blocking your most distracting apps before the next session.";
    }
    
    if (appSwitchCount > 10) {
      return "💡 Tip: Minimize app switching by preparing all materials before starting.";
    }
    
    if (score < 60) {
      return "💡 Tip: Try shorter 25-minute sessions to build focus gradually.";
    }
    
    if (score >= 90) {
      return "💡 Tip: You're in the zone! Try extending your next session.";
    }
    
    return "💡 Tip: Take regular breaks to maintain peak focus.";
  }
}

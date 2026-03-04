import '../../data/repositories/distraction_event_repository.dart';
import '../../data/repositories/study_session_repository.dart';

/// Analyzes distraction patterns and generates insights
class DistractionAnalyzer {
  final DistractionEventRepository _distractionRepository;
  final StudySessionRepository _sessionRepository;

  DistractionAnalyzer({
    DistractionEventRepository? distractionRepository,
    StudySessionRepository? sessionRepository,
  })  : _distractionRepository = distractionRepository ?? DistractionEventRepository(),
        _sessionRepository = sessionRepository ?? StudySessionRepository();

  /// Find the hour of day when user gets most distracted
  Future<Map<String, dynamic>> getPeakDistractionTime({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final start = startDate ?? DateTime.now().subtract(const Duration(days: 7));
    final end = endDate ?? DateTime.now();
    
    final hourlyCount = await _distractionRepository.getDistractionsByHour(
      startDate: start,
      endDate: end,
    );

    if (hourlyCount.isEmpty) {
      return {
        'peakHour': 12,
        'peakHourFormatted': '12:00 PM',
        'distractionCount': 0,
        'hourlyBreakdown': {},
        'timeOfDay': 'afternoon',
      };
    }

    // Find peak hour
    int peakHour = 0;
    int maxDistractions = 0;
    hourlyCount.forEach((hour, count) {
      if (count > maxDistractions) {
        maxDistractions = count;
        peakHour = hour;
      }
    });

    return {
      'peakHour': peakHour,
      'peakHourFormatted': _formatHour(peakHour),
      'distractionCount': maxDistractions,
      'hourlyBreakdown': hourlyCount,
      'timeOfDay': _getTimeOfDay(peakHour),
    };
  }

  /// Identify most distracting apps
  Future<List<Map<String, dynamic>>> getTopDistractingApps({
    DateTime? startDate,
    DateTime? endDate,
    int limit = 5,
  }) async {
    final start = startDate ?? DateTime.now().subtract(const Duration(days: 7));
    final end = endDate ?? DateTime.now();
    
    return await _distractionRepository.getTopDistractingApps(
      startDate: start,
      endDate: end,
      limit: limit,
    );
  }

  /// Get average focus score for a period
  Future<double> getAverageFocusScore({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final start = startDate ?? DateTime.now().subtract(const Duration(days: 7));
    final end = endDate ?? DateTime.now();
    
    final sessions = await _sessionRepository.getSessionsByDateRange(start, end);
    
    if (sessions.isEmpty) return 0.0;
    
    final completedSessions = sessions.where((s) => s.focusScore != null).toList();
    if (completedSessions.isEmpty) return 0.0;
    
    final totalScore = completedSessions.fold<double>(
      0.0,
      (sum, session) => sum + (session.focusScore ?? 0),
    );
    
    return totalScore / completedSessions.length;
  }

  /// Generate comprehensive distraction insight
  Future<String> getDistractionInsight() async {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));

    final peakData = await getPeakDistractionTime(
      startDate: weekAgo,
      endDate: now,
    );

    final topApps = await getTopDistractingApps(
      startDate: weekAgo,
      endDate: now,
      limit: 3,
    );

    final avgScore = await getAverageFocusScore(
      startDate: weekAgo,
      endDate: now,
    );

    String timeOfDay = peakData['timeOfDay'] as String;

    String insight = "📊 Your Weekly Distraction Pattern\n\n";
    
    // Peak time insight
    if (peakData['distractionCount'] > 0) {
      insight += "🕐 Peak Distraction Time: ${peakData['peakHourFormatted']}\n";
      insight += "You're most distracted during $timeOfDay hours.\n\n";
    }

    // Top distracting apps
    if (topApps.isNotEmpty) {
      insight += "📱 Top Distractions:\n";
      for (int i = 0; i < topApps.length; i++) {
        insight += "${i + 1}. ${topApps[i]['appName']} (${topApps[i]['count']} times)\n";
      }
      insight += "\n";
    }

    // Focus score insight
    insight += "⭐ Average Focus Score: ${avgScore.toStringAsFixed(0)}/100\n\n";

    // Recommendations
    insight += "💡 Recommendations:\n";
    if (avgScore < 60) {
      insight += "• Try shorter 25-minute sessions to build focus\n";
    }
    if (topApps.isNotEmpty) {
      insight += "• Consider blocking ${topApps[0]['appName']} during study time\n";
    }
    if (peakData['distractionCount'] > 0) {
      insight += "• Schedule important work outside of $timeOfDay hours\n";
    }

    return insight;
  }

  static String _formatHour(int hour) {
    if (hour == 0) return '12:00 AM';
    if (hour < 12) return '$hour:00 AM';
    if (hour == 12) return '12:00 PM';
    return '${hour - 12}:00 PM';
  }

  static String _getTimeOfDay(int hour) {
    if (hour >= 5 && hour < 12) return 'morning';
    if (hour >= 12 && hour < 17) return 'afternoon';
    if (hour >= 17 && hour < 21) return 'evening';
    return 'night';
  }
}

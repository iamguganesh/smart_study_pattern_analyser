import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/study_session_repository.dart';
import '../../data/repositories/focus_metric_repository.dart';
import '../../data/models/study_session_model.dart';

/// Repository providers
final _studySessionRepositoryProvider = Provider((ref) => StudySessionRepository());
final _focusMetricRepositoryProvider = Provider((ref) => FocusMetricRepository());

/// Today's total study time in minutes
final todayStudyTimeProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(_studySessionRepositoryProvider);
  return await repository.getTodayStudyMinutes();
});

/// This week's total study time in minutes
final weekStudyTimeProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(_studySessionRepositoryProvider);
  return await repository.getWeekStudyMinutes(7);
});

/// Current study streak (consecutive days)
final currentStreakProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(_studySessionRepositoryProvider);
  return await repository.getCurrentStreak();
});

/// Today's focus index (0-100)
final focusIndexProvider = FutureProvider<double>((ref) async {
  final repository = ref.watch(_focusMetricRepositoryProvider);
  return await repository.getTodayFocusIndex();
});

/// Recent study sessions (last 10)
final recentSessionsProvider = FutureProvider<List<StudySessionModel>>((ref) async {
  final repository = ref.watch(_studySessionRepositoryProvider);
  return await repository.getAllSessions(limit: 10);
});

/// Most productive hour of the day
final mostProductiveHourProvider = FutureProvider<int?>((ref) async {
  final repository = ref.watch(_studySessionRepositoryProvider);
  return await repository.getMostProductiveHour();
});

/// Today's completed session count
final todaySessionCountProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(_studySessionRepositoryProvider);
  final now = DateTime.now();
  final stats = await repository.getSessionStats(now);
  return (stats['session_count'] as int?) ?? 0;
});

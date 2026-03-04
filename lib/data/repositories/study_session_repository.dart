import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/study_session_model.dart';

class StudySessionRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> createSession(StudySessionModel session) async {
    final db = await _dbHelper.database;
    return await db.insert('study_sessions', session.toMap());
  }

  Future<StudySessionModel?> getSession(int id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'study_sessions',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isEmpty) return null;
    return StudySessionModel.fromMap(maps.first);
  }

  Future<StudySessionModel?> getActiveSession() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'study_sessions',
      where: 'status IN (?, ?)',
      whereArgs: ['active', 'break'],
      orderBy: 'start_time DESC',
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return StudySessionModel.fromMap(maps.first);
  }

  Future<List<StudySessionModel>> getAllSessions({int? limit}) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'study_sessions',
      orderBy: 'start_time DESC',
      limit: limit,
    );

    return maps.map((map) => StudySessionModel.fromMap(map)).toList();
  }

  Future<List<StudySessionModel>> getSessionsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'study_sessions',
      where: 'start_time >= ? AND start_time <= ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'start_time DESC',
    );

    return maps.map((map) => StudySessionModel.fromMap(map)).toList();
  }

  Future<int> updateSession(StudySessionModel session) async {
    final db = await _dbHelper.database;
    return await db.update(
      'study_sessions',
      session.toMap(),
      where: 'id = ?',
      whereArgs: [session.id],
    );
  }

  Future<int> deleteSession(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'study_sessions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Map<String, dynamic>> getSessionStats(DateTime date) async {
    final db = await _dbHelper.database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final result = await db.rawQuery('''
      SELECT 
        COUNT(*) as session_count,
        SUM(duration_minutes) as total_minutes,
        AVG(focus_score) as avg_focus_score,
        SUM(distraction_count) as total_distractions,
        SUM(app_switch_count) as total_switches
      FROM study_sessions
      WHERE start_time >= ? AND start_time < ?
        AND status = 'completed'
    ''', [startOfDay.millisecondsSinceEpoch, endOfDay.millisecondsSinceEpoch]);

    return result.first;
  }

  /// Get total study minutes for today
  Future<int> getTodayStudyMinutes() async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final result = await db.rawQuery('''
      SELECT SUM(duration_minutes) as total
      FROM study_sessions
      WHERE start_time >= ? AND start_time < ?
        AND status = 'completed'
    ''', [startOfDay.millisecondsSinceEpoch, endOfDay.millisecondsSinceEpoch]);

    return (result.first['total'] as int?) ?? 0;
  }

  /// Get total study minutes for the last N days
  Future<int> getWeekStudyMinutes([int days = 7]) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final startDate = now.subtract(Duration(days: days));

    final result = await db.rawQuery('''
      SELECT SUM(duration_minutes) as total
      FROM study_sessions
      WHERE start_time >= ?
        AND status = 'completed'
    ''', [startDate.millisecondsSinceEpoch]);

    return (result.first['total'] as int?) ?? 0;
  }

  /// Calculate current study streak (consecutive days with sessions)
  Future<int> getCurrentStreak() async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    int streak = 0;
    DateTime checkDate = DateTime(now.year, now.month, now.day);

    while (true) {
      final startOfDay = checkDate;
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final result = await db.rawQuery('''
        SELECT COUNT(*) as count
        FROM study_sessions
        WHERE start_time >= ? AND start_time < ?
          AND status = 'completed'
      ''', [startOfDay.millisecondsSinceEpoch, endOfDay.millisecondsSinceEpoch]);

      final count = result.first['count'] as int;
      if (count > 0) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    return streak;
  }

  /// Get the most productive hour of the day based on session start times
  Future<int?> getMostProductiveHour() async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final last30Days = now.subtract(const Duration(days: 30));

    final sessions = await getSessionsByDateRange(last30Days, now);
    if (sessions.isEmpty) return null;

    // Count sessions by hour
    final hourCounts = <int, int>{};
    for (final session in sessions) {
      final hour = session.startTime.hour;
      hourCounts[hour] = (hourCounts[hour] ?? 0) + 1;
    }

    // Find hour with most sessions
    int? maxHour;
    int maxCount = 0;
    hourCounts.forEach((hour, count) {
      if (count > maxCount) {
        maxCount = count;
        maxHour = hour;
      }
    });

    return maxHour;
  }

  /// Get hourly breakdown for a specific day (for Day view)
  Future<Map<int, int>> getHourlyBreakdown(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final sessions = await getSessionsByDateRange(startOfDay, endOfDay);

    final hourlyData = <int, int>{};
    for (final session in sessions) {
      final hour = session.startTime.hour;
      final minutes = session.durationMinutes ?? 0;
      hourlyData[hour] = (hourlyData[hour] ?? 0) + minutes;
    }

    return hourlyData;
  }

  /// Get daily breakdown for a date range (for Week/Month view)
  Future<Map<String, int>> getDailyBreakdown(
    DateTime start,
    DateTime end,
  ) async {
    final sessions = await getSessionsByDateRange(start, end);
    final dailyData = <String, int>{};

    for (final session in sessions) {
      final dateKey = '${session.startTime.year}-${session.startTime.month.toString().padLeft(2, '0')}-${session.startTime.day.toString().padLeft(2, '0')}';
      final minutes = session.durationMinutes ?? 0;
      dailyData[dateKey] = (dailyData[dateKey] ?? 0) + minutes;
    }

    return dailyData;
  }

  /// Get monthly breakdown for a date range (for Year view)
  Future<Map<int, int>> getMonthlyBreakdown(
    DateTime start,
    DateTime end,
  ) async {
    final sessions = await getSessionsByDateRange(start, end);
    final monthlyData = <int, int>{};

    for (final session in sessions) {
      final month = session.startTime.month;
      final minutes = session.durationMinutes ?? 0;
      monthlyData[month] = (monthlyData[month] ?? 0) + minutes;
    }

    return monthlyData;
  }
}

import '../database/database_helper.dart';
import '../models/distraction_event_model.dart';

/// Repository for managing distraction events
class DistractionEventRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Create a new distraction event
  Future<int> createEvent(DistractionEventModel event) async {
    final db = await _dbHelper.database;
    return await db.insert('distraction_events', event.toMap());
  }

  /// Get all distraction events for a session
  Future<List<DistractionEventModel>> getEventsBySession(int sessionId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'distraction_events',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );
    return maps.map((map) => DistractionEventModel.fromMap(map)).toList();
  }

  /// Get distraction events within a date range
  Future<List<DistractionEventModel>> getEventsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'distraction_events',
      where: 'timestamp >= ? AND timestamp <= ?',
      whereArgs: [
        startDate.millisecondsSinceEpoch,
        endDate.millisecondsSinceEpoch,
      ],
      orderBy: 'timestamp ASC',
    );
    return maps.map((map) => DistractionEventModel.fromMap(map)).toList();
  }

  /// Get count of distractions by hour of day
  Future<Map<int, int>> getDistractionsByHour({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final events = await getEventsByDateRange(
      startDate ?? DateTime.now().subtract(const Duration(days: 7)),
      endDate ?? DateTime.now(),
    );

    Map<int, int> hourlyCount = {};
    for (var event in events) {
      int hour = event.timestamp.hour;
      hourlyCount[hour] = (hourlyCount[hour] ?? 0) + 1;
    }
    return hourlyCount;
  }

  /// Get top distracting apps
  Future<List<Map<String, dynamic>>> getTopDistractingApps({
    DateTime? startDate,
    DateTime? endDate,
    int limit = 5,
  }) async {
    final events = await getEventsByDateRange(
      startDate ?? DateTime.now().subtract(const Duration(days: 7)),
      endDate ?? DateTime.now(),
    );

    Map<String, int> appCounts = {};
    for (var event in events) {
      appCounts[event.appName] = (appCounts[event.appName] ?? 0) + 1;
    }

    var sorted = appCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(limit).map((e) => {
      'appName': e.key,
      'count': e.value,
    }).toList();
  }

  /// Delete all events for a session
  Future<int> deleteEventsBySession(int sessionId) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'distraction_events',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
  }

  /// Delete all events
  Future<int> deleteAllEvents() async {
    final db = await _dbHelper.database;
    return await db.delete('distraction_events');
  }
}

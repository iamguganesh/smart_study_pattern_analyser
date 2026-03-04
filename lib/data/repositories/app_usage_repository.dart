import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/app_usage_model.dart';

class AppUsageRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> createUsageRecord(AppUsageModel usage) async {
    final db = await _dbHelper.database;
    return await db.insert('app_usage_records', usage.toMap());
  }

  Future<List<AppUsageModel>> getUsageBySession(int sessionId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'app_usage_records',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'start_time ASC',
    );

    return maps.map((map) => AppUsageModel.fromMap(map)).toList();
  }

  Future<List<AppUsageModel>> getDistractionsBySession(int sessionId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'app_usage_records',
      where: 'session_id = ? AND is_distraction = 1',
      whereArgs: [sessionId],
      orderBy: 'start_time ASC',
    );

    return maps.map((map) => AppUsageModel.fromMap(map)).toList();
  }

  Future<Map<String, int>> getAppUsageSummary(DateTime date) async {
    final db = await _dbHelper.database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final result = await db.rawQuery('''
      SELECT 
        package_name,
        SUM(duration_seconds) as total_seconds
      FROM app_usage_records
      WHERE start_time >= ? AND start_time < ?
      GROUP BY package_name
      ORDER BY total_seconds DESC
    ''', [startOfDay.millisecondsSinceEpoch, endOfDay.millisecondsSinceEpoch]);

    return Map.fromEntries(
      result.map((row) => MapEntry(
        row['package_name'] as String,
        row['total_seconds'] as int,
      )),
    );
  }

  Future<int> updateUsageRecord(AppUsageModel usage) async {
    final db = await _dbHelper.database;
    return await db.update(
      'app_usage_records',
      usage.toMap(),
      where: 'id = ?',
      whereArgs: [usage.id],
    );
  }

  Future<int> deleteUsageRecord(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'app_usage_records',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Get app usage by date range for analytics
  Future<List<AppUsageModel>> getAppUsageByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'app_usage_records',
      where: 'start_time >= ? AND start_time <= ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'start_time ASC',
    );

    return maps.map((map) => AppUsageModel.fromMap(map)).toList();
  }

  /// Get top apps by usage for a date range
  Future<List<Map<String, dynamic>>> getTopAppsByUsage(
    DateTime start,
    DateTime end, {
    int limit = 10,
  }) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('''
      SELECT 
        package_name,
        app_name,
        SUM(duration_seconds) as total_seconds,
        COUNT(*) as usage_count
      FROM app_usage_records
      WHERE start_time >= ? AND start_time <= ?
      GROUP BY package_name
      ORDER BY total_seconds DESC
      LIMIT ?
    ''', [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch, limit]);

    return result;
  }

  /// Get app usage for a specific date
  Future<List<AppUsageModel>> getUsageByDate(String dateStr) async {
    final db = await _dbHelper.database;
    
    // Parse date string (format: YYYY-MM-DD)
    final parts = dateStr.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);
    
    final startOfDay = DateTime(year, month, day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    
    final List<Map<String, dynamic>> maps = await db.query(
      'app_usage_records',
      where: 'start_time >= ? AND start_time < ?',
      whereArgs: [startOfDay.millisecondsSinceEpoch, endOfDay.millisecondsSinceEpoch],
      orderBy: 'start_time ASC',
    );

    return maps.map((map) => AppUsageModel.fromMap(map)).toList();
  }
}

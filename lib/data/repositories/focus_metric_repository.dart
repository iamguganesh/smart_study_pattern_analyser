import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/focus_metric_model.dart';

class FocusMetricRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> createOrUpdateMetric(FocusMetricModel metric) async {
    final db = await _dbHelper.database;
    
    // Try to insert, if conflict (date exists), update instead
    return await db.insert(
      'focus_metrics',
      metric.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<FocusMetricModel?> getMetricByDate(DateTime date) async {
    final db = await _dbHelper.database;
    final dateStr = _formatDate(date);
    
    final List<Map<String, dynamic>> maps = await db.query(
      'focus_metrics',
      where: 'date = ?',
      whereArgs: [dateStr],
    );

    if (maps.isEmpty) return null;
    return FocusMetricModel.fromMap(maps.first);
  }

  Future<List<FocusMetricModel>> getMetricsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _dbHelper.database;
    final startStr = _formatDate(start);
    final endStr = _formatDate(end);

    final List<Map<String, dynamic>> maps = await db.query(
      'focus_metrics',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startStr, endStr],
      orderBy: 'date ASC',
    );

    return maps.map((map) => FocusMetricModel.fromMap(map)).toList();
  }

  Future<List<FocusMetricModel>> getRecentMetrics(int days) async {
    final db = await _dbHelper.database;
    final endDate = DateTime.now();
    final startDate = endDate.subtract(Duration(days: days));

    return await getMetricsByDateRange(startDate, endDate);
  }

  Future<double> getAverageFocusIndex(int days) async {
    final db = await _dbHelper.database;
    final endDate = DateTime.now();
    final startDate = endDate.subtract(Duration(days: days));
    final startStr = _formatDate(startDate);
    final endStr = _formatDate(endDate);

    final result = await db.rawQuery('''
      SELECT AVG(focus_index) as avg_focus
      FROM focus_metrics
      WHERE date >= ? AND date <= ?
    ''', [startStr, endStr]);

    return (result.first['avg_focus'] as num?)?.toDouble() ?? 0.0;
  }

  Future<Map<String, dynamic>> getOverallStats() async {
    final db = await _dbHelper.database;

    final result = await db.rawQuery('''
      SELECT 
        SUM(total_study_minutes) as total_study,
        SUM(session_count) as total_sessions,
        AVG(focus_index) as avg_focus,
        SUM(distraction_count) as total_distractions
      FROM focus_metrics
    ''');

    return result.first;
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Get today's focus index
  Future<double> getTodayFocusIndex() async {
    final now = DateTime.now();
    final metric = await getMetricByDate(now);
    return metric?.focusIndex ?? 0.0;
  }
}

import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/app_usage_context.dart';

class UsageIntentRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Save user's intent response for training data
  Future<int> saveUserIntent(AppUsageContext context) async {
    final db = await _dbHelper.database;
    
    final data = {
      'package_name': context.packageName,
      'app_name': context.appName,
      'duration_seconds': context.durationSeconds,
      'during_study_session': context.duringStudySession ? 1 : 0,
      'open_count_last_hour': context.openCountLastHour,
      'time_of_day': context.startTime.hour,
      'user_intent': context.userIntent?.name ?? 'unknown',
      'ml_predicted_score': context.mlPredictedScore,
      'timestamp': context.timestamp.millisecondsSinceEpoch,
    };
    
    return await db.insert('usage_intents', data);
  }

  /// Get all user intent responses for a specific app
  Future<List<AppUsageContext>> getIntentsByApp(String packageName) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'usage_intents',
      where: 'package_name = ?',
      whereArgs: [packageName],
      orderBy: 'timestamp DESC',
    );

    return maps.map((map) => _fromIntentMap(map)).toList();
  }

  /// Get recent user intent responses (for ML training)
  Future<List<AppUsageContext>> getRecentIntents({int limit = 100}) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'usage_intents',
      orderBy: 'timestamp DESC',
      limit: limit,
    );

    return maps.map((map) => _fromIntentMap(map)).toList();
  }

  /// Get intent statistics for an app
  Future<Map<String, int>> getIntentStats(String packageName) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('''
      SELECT user_intent, COUNT(*) as count
      FROM usage_intents
      WHERE package_name = ?
      GROUP BY user_intent
    ''', [packageName]);

    final stats = <String, int>{};
    for (final row in result) {
      stats[row['user_intent'] as String] = row['count'] as int;
    }
    return stats;
  }

  /// Check if we have enough training data for an app
  Future<bool> hasEnoughTrainingData(String packageName, {int minSamples = 10}) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) as count
      FROM usage_intents
      WHERE package_name = ?
    ''', [packageName]);

    final count = result.first['count'] as int;
    return count >= minSamples;
  }

  /// Delete old intent data (keep last 30 days)
  Future<int> cleanOldData() async {
    final db = await _dbHelper.database;
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    
    return await db.delete(
      'usage_intents',
      where: 'timestamp < ?',
      whereArgs: [thirtyDaysAgo.millisecondsSinceEpoch],
    );
  }

  AppUsageContext _fromIntentMap(Map<String, dynamic> map) {
    return AppUsageContext(
      id: map['id'] as int,
      packageName: map['package_name'] as String,
      appName: map['app_name'] as String?,
      startTime: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      durationSeconds: map['duration_seconds'] as int,
      duringStudySession: (map['during_study_session'] as int) == 1,
      openCountLastHour: map['open_count_last_hour'] as int,
      userIntent: UsageIntent.values.firstWhere(
        (e) => e.name == map['user_intent'],
        orElse: () => UsageIntent.distraction,
      ),
      mlPredictedScore: (map['ml_predicted_score'] as num?)?.toDouble(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
    );
  }
}

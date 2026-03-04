import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/blocked_app_model.dart';

class BlockedAppRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Create or update a blocked app
  Future<int> createBlockedApp(BlockedAppModel app) async {
    final db = await _dbHelper.database;
    return await db.insert(
      'blocked_apps',
      app.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Update an existing blocked app
  Future<int> updateBlockedApp(BlockedAppModel app) async {
    final db = await _dbHelper.database;
    return await db.update(
      'blocked_apps',
      app.toMap(),
      where: 'id = ?',
      whereArgs: [app.id],
    );
  }

  /// Delete a blocked app by ID
  Future<int> deleteBlockedApp(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'blocked_apps',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete a blocked app by package name
  Future<int> deleteBlockedAppByPackage(String packageName) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'blocked_apps',
      where: 'package_name = ?',
      whereArgs: [packageName],
    );
  }

  /// Get all blocked apps
  Future<List<BlockedAppModel>> getAllBlockedApps() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'blocked_apps',
      orderBy: 'app_name ASC',
    );

    return maps.map((map) => BlockedAppModel.fromMap(map)).toList();
  }

  /// Get only apps that are marked as blocked (is_blocked = 1)
  Future<List<BlockedAppModel>> getBlockedApps() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'blocked_apps',
      where: 'is_blocked = ?',
      whereArgs: [1],
      orderBy: 'app_name ASC',
    );

    return maps.map((map) => BlockedAppModel.fromMap(map)).toList();
  }

  /// Get only apps that are allowed (is_blocked = 0)
  Future<List<BlockedAppModel>> getAllowedApps() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'blocked_apps',
      where: 'is_blocked = ?',
      whereArgs: [0],
      orderBy: 'app_name ASC',
    );

    return maps.map((map) => BlockedAppModel.fromMap(map)).toList();
  }

  /// Get list of blocked package names (for platform channel)
  Future<List<String>> getBlockedAppPackages() async {
    final apps = await getBlockedApps();
    return apps.map((app) => app.packageName).toList();
  }

  /// Get list of allowed package names (for platform channel)
  Future<List<String>> getAllowedAppPackages() async {
    final apps = await getAllowedApps();
    return apps.map((app) => app.packageName).toList();
  }

  /// Toggle app block status
  Future<int> toggleAppBlockStatus(String packageName) async {
    final db = await _dbHelper.database;
    
    // First, get current status
    final List<Map<String, dynamic>> maps = await db.query(
      'blocked_apps',
      where: 'package_name = ?',
      whereArgs: [packageName],
      limit: 1,
    );

    if (maps.isEmpty) {
      throw Exception('App not found: $packageName');
    }

    final currentStatus = (maps.first['is_blocked'] as int) == 1;
    final newStatus = !currentStatus;

    return await db.update(
      'blocked_apps',
      {'is_blocked': newStatus ? 1 : 0},
      where: 'package_name = ?',
      whereArgs: [packageName],
    );
  }

  /// Set app block status explicitly
  Future<int> setAppBlockStatus(String packageName, bool isBlocked) async {
    final db = await _dbHelper.database;
    return await db.update(
      'blocked_apps',
      {'is_blocked': isBlocked ? 1 : 0},
      where: 'package_name = ?',
      whereArgs: [packageName],
    );
  }

  /// Get apps by category
  Future<List<BlockedAppModel>> getAppsByCategory(String category) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'blocked_apps',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'app_name ASC',
    );

    return maps.map((map) => BlockedAppModel.fromMap(map)).toList();
  }

  /// Check if an app is blocked
  Future<bool> isAppBlocked(String packageName) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'blocked_apps',
      where: 'package_name = ? AND is_blocked = ?',
      whereArgs: [packageName, 1],
      limit: 1,
    );

    return maps.isNotEmpty;
  }

  /// Check if an app exists in the database
  Future<bool> appExists(String packageName) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'blocked_apps',
      where: 'package_name = ?',
      whereArgs: [packageName],
      limit: 1,
    );

    return maps.isNotEmpty;
  }

  /// Get blocked app by package name
  Future<BlockedAppModel?> getAppByPackage(String packageName) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'blocked_apps',
      where: 'package_name = ?',
      whereArgs: [packageName],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return BlockedAppModel.fromMap(maps.first);
  }

  /// Clear all blocked apps
  Future<void> clearAllBlockedApps() async {
    final db = await _dbHelper.database;
    await db.delete('blocked_apps');
  }

  /// Block all apps in a specific category
  Future<int> blockCategory(String category) async {
    final db = await _dbHelper.database;
    return await db.update(
      'blocked_apps',
      {'is_blocked': 1},
      where: 'category = ?',
      whereArgs: [category],
    );
  }

  /// Allow all apps in a specific category
  Future<int> allowCategory(String category) async {
    final db = await _dbHelper.database;
    return await db.update(
      'blocked_apps',
      {'is_blocked': 0},
      where: 'category = ?',
      whereArgs: [category],
    );
  }

  /// Get count of blocked apps
  Future<int> getBlockedAppsCount() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM blocked_apps WHERE is_blocked = 1'
    );
    return result.first['count'] as int;
  }

  /// Get count of apps by category
  Future<Map<String, int>> getAppCountByCategory() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT category, COUNT(*) as count FROM blocked_apps GROUP BY category'
    );
    
    final Map<String, int> categoryCounts = {};
    for (final row in result) {
      final category = row['category'] as String?;
      final count = row['count'] as int;
      if (category != null) {
        categoryCounts[category] = count;
      }
    }
    
    return categoryCounts;
  }
}

import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/allowed_app_model.dart';

class AllowedAppRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> addAllowedApp(AllowedAppModel app) async {
    final db = await _dbHelper.database;
    return await db.insert(
      'allowed_apps',
      app.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<AllowedAppModel>> getAllowedApps() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'allowed_apps',
      where: 'is_allowed = ?',
      whereArgs: [1],
      orderBy: 'app_name ASC',
    );

    return maps.map((map) => AllowedAppModel.fromMap(map)).toList();
  }

  Future<List<AllowedAppModel>> getAllApps() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'allowed_apps',
      orderBy: 'app_name ASC',
    );

    return maps.map((map) => AllowedAppModel.fromMap(map)).toList();
  }

  Future<bool> isAppAllowed(String packageName) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'allowed_apps',
      where: 'package_name = ? AND is_allowed = ?',
      whereArgs: [packageName, 1],
      limit: 1,
    );

    return maps.isNotEmpty;
  }

  Future<int> updateAllowedApp(AllowedAppModel app) async {
    final db = await _dbHelper.database;
    return await db.update(
      'allowed_apps',
      app.toMap(),
      where: 'id = ?',
      whereArgs: [app.id],
    );
  }

  Future<int> removeAllowedApp(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'allowed_apps',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> toggleAppAllowed(String packageName, bool isAllowed) async {
    final db = await _dbHelper.database;
    return await db.update(
      'allowed_apps',
      {'is_allowed': isAllowed ? 1 : 0},
      where: 'package_name = ?',
      whereArgs: [packageName],
    );
  }

  Future<void> clearAllAllowedApps() async {
    final db = await _dbHelper.database;
    await db.delete('allowed_apps');
  }

  Future<List<String>> getAllowedAppNames() async {
    final apps = await getAllowedApps();
    return apps.map((app) => app.packageName).toList();
  }
}

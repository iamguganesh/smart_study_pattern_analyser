import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/app_classification_model.dart';

class AppClassificationRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> createClassification(AppClassificationModel classification) async {
    final db = await _dbHelper.database;
    return await db.insert('app_classifications', classification.toMap());
  }

  Future<AppClassificationModel?> getClassificationByPackage(String packageName) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'app_classifications',
      where: 'package_name = ?',
      whereArgs: [packageName],
    );

    if (maps.isEmpty) return null;
    return AppClassificationModel.fromMap(maps.first);
  }

  Future<List<AppClassificationModel>> getAllClassifications() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'app_classifications',
      orderBy: 'usage_count DESC',
    );

    return maps.map((map) => AppClassificationModel.fromMap(map)).toList();
  }

  Future<List<AppClassificationModel>> getClassificationsByCategory(String category) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'app_classifications',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'usage_count DESC',
    );

    return maps.map((map) => AppClassificationModel.fromMap(map)).toList();
  }

  Future<int> updateClassification(AppClassificationModel classification) async {
    final db = await _dbHelper.database;
    return await db.update(
      'app_classifications',
      classification.toMap(),
      where: 'id = ?',
      whereArgs: [classification.id],
    );
  }

  Future<int> deleteClassification(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'app_classifications',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

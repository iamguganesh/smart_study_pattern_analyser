import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/reminder_model.dart';

class ReminderRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Create a new reminder
  Future<ReminderModel> createReminder(ReminderModel reminder) async {
    final db = await _dbHelper.database;
    final id = await db.insert('reminders', reminder.toMap());
    return reminder.copyWith(id: id);
  }

  /// Get all reminders
  Future<List<ReminderModel>> getAllReminders() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'reminders',
      orderBy: 'scheduled_time ASC',
    );
    return maps.map((map) => ReminderModel.fromMap(map)).toList();
  }

  /// Get active (enabled) reminders
  Future<List<ReminderModel>> getActiveReminders() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'reminders',
      where: 'is_enabled = ?',
      whereArgs: [1],
      orderBy: 'scheduled_time ASC',
    );
    return maps.map((map) => ReminderModel.fromMap(map)).toList();
  }

  /// Get reminder by ID
  Future<ReminderModel?> getReminderById(int id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'reminders',
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (maps.isEmpty) return null;
    return ReminderModel.fromMap(maps.first);
  }

  /// Update a reminder
  Future<int> updateReminder(ReminderModel reminder) async {
    final db = await _dbHelper.database;
    return await db.update(
      'reminders',
      reminder.toMap(),
      where: 'id = ?',
      whereArgs: [reminder.id],
    );
  }

  /// Toggle reminder enabled status
  Future<int> toggleReminder(int id, bool isEnabled) async {
    final db = await _dbHelper.database;
    return await db.update(
      'reminders',
      {'is_enabled': isEnabled ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Update last notified time
  Future<int> updateLastNotified(int id, DateTime time) async {
    final db = await _dbHelper.database;
    return await db.update(
      'reminders',
      {'last_notified': time.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete a reminder
  Future<int> deleteReminder(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'reminders',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Get reminders due for notification (within next 5 minutes)
  Future<List<ReminderModel>> getDueReminders() async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final fiveMinutesLater = now.add(const Duration(minutes: 5));
    
    final List<Map<String, dynamic>> maps = await db.query(
      'reminders',
      where: 'is_enabled = ? AND scheduled_time >= ? AND scheduled_time <= ?',
      whereArgs: [
        1,
        now.millisecondsSinceEpoch,
        fiveMinutesLater.millisecondsSinceEpoch,
      ],
    );
    
    return maps.map((map) => ReminderModel.fromMap(map)).toList();
  }

  /// Delete all reminders
  Future<int> deleteAllReminders() async {
    final db = await _dbHelper.database;
    return await db.delete('reminders');
  }
}

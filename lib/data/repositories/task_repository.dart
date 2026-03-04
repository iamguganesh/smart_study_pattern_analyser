import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart' as local_db;
import '../models/task_model.dart';

class TaskRepository {
  final local_db.DatabaseHelper _dbHelper = local_db.DatabaseHelper.instance;

  /// Create a new task
  Future<TaskModel> createTask(TaskModel task) async {
    final db = await _dbHelper.database;
    final id = await db.insert('tasks', task.toMap());
    return task.copyWith(id: id);
  }

  /// Get all tasks
  Future<List<TaskModel>> getAllTasks() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'tasks',
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => TaskModel.fromMap(maps[i]));
  }

  /// Get pending tasks
  Future<List<TaskModel>> getPendingTasks() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'tasks',
      where: 'is_completed = ?',
      whereArgs: [0],
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => TaskModel.fromMap(maps[i]));
  }

  /// Get completed tasks
  Future<List<TaskModel>> getCompletedTasks() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'tasks',
      where: 'is_completed = ?',
      whereArgs: [1],
      orderBy: 'completed_at DESC',
    );
    return List.generate(maps.length, (i) => TaskModel.fromMap(maps[i]));
  }

  /// Get tasks for a specific session
  Future<List<TaskModel>> getTasksBySession(int sessionId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'tasks',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => TaskModel.fromMap(maps[i]));
  }

  /// Update a task
  Future<void> updateTask(TaskModel task) async {
    final db = await _dbHelper.database;
    await db.update(
      'tasks',
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  /// Complete a task
  Future<TaskModel> completeTask(int taskId) async {
    final db = await _dbHelper.database;
    final task = await getTaskById(taskId);
    final completedTask = task.copyWith(
      isCompleted: true,
      completedAt: DateTime.now(),
    );
    await updateTask(completedTask);
    return completedTask;
  }

  /// Get task by ID
  Future<TaskModel> getTaskById(int id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) {
      throw Exception('Task not found');
    }
    return TaskModel.fromMap(maps.first);
  }

  /// Delete a task
  Future<void> deleteTask(int id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Get total points earned
  Future<int> getTotalPoints() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT SUM(points) as total FROM tasks WHERE is_completed = 1',
    );
    return (result.first['total'] as int?) ?? 0;
  }

  /// Get points earned today
  Future<int> getTodayPoints() async {
    final db = await _dbHelper.database;
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final result = await db.rawQuery(
      'SELECT SUM(points) as total FROM tasks WHERE is_completed = 1 AND completed_at >= ?',
      [startOfDay.toIso8601String()],
    );
    return (result.first['total'] as int?) ?? 0;
  }

  /// Get completion streak (consecutive days with completed tasks)
  Future<int> getCompletionStreak() async {
    final db = await _dbHelper.database;
    final completedTasks = await getCompletedTasks();
    
    if (completedTasks.isEmpty) return 0;
    
    int streak = 0;
    DateTime currentDate = DateTime.now();
    
    for (int i = 0; i < 365; i++) {
      final dayStart = DateTime(currentDate.year, currentDate.month, currentDate.day);
      final dayEnd = dayStart.add(const Duration(days: 1));
      
      final hasTaskOnDay = completedTasks.any((task) {
        final completedAt = task.completedAt!;
        return completedAt.isAfter(dayStart) && completedAt.isBefore(dayEnd);
      });
      
      if (hasTaskOnDay) {
        streak++;
        currentDate = currentDate.subtract(const Duration(days: 1));
      } else {
        // Allow one day gap for today if no tasks completed yet
        if (i == 0) {
          currentDate = currentDate.subtract(const Duration(days: 1));
          continue;
        }
        break;
      }
    }
    
    return streak;
  }
}

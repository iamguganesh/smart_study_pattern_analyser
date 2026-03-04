import '../models/task_model.dart';
import '../repositories/task_repository.dart';

class TaskSeeder {
  final TaskRepository _repository = TaskRepository();

  /// Seeds the database with default tasks if no tasks exist
  Future<void> seedDefaultTasks() async {
    // Check if tasks already exist
    final existingTasks = await _repository.getAllTasks();
    if (existingTasks.isNotEmpty) {
      return; // Don't seed if tasks already exist
    }

    // Create default study-related tasks
    final defaultTasks = [
      TaskModel(
        title: 'Complete your first study session',
        description: 'Start a study session and experience focused learning',
        points: 20,
        createdAt: DateTime.now(),
      ),
      TaskModel(
        title: 'Study for 25 minutes without distraction',
        description: 'Complete a Pomodoro session with full focus',
        points: 30,
        createdAt: DateTime.now(),
      ),
      TaskModel(
        title: 'Study for 1 hour continuously',
        description: 'Achieve deep focus for a full hour',
        points: 50,
        createdAt: DateTime.now(),
      ),
      TaskModel(
        title: 'Complete 3 study sessions in one day',
        description: 'Build momentum with multiple focused sessions',
        points: 40,
        createdAt: DateTime.now(),
      ),
      TaskModel(
        title: 'Maintain a 3-day study streak',
        description: 'Study consistently for three days in a row',
        points: 60,
        createdAt: DateTime.now(),
      ),
      TaskModel(
        title: 'Block distracting apps during study',
        description: 'Use the app blocking feature to stay focused',
        points: 25,
        createdAt: DateTime.now(),
      ),
      TaskModel(
        title: 'Review your weekly analytics',
        description: 'Check your progress and identify patterns',
        points: 15,
        createdAt: DateTime.now(),
      ),
      TaskModel(
        title: 'Set up your allowed apps list',
        description: 'Configure which apps you can use during study time',
        points: 15,
        createdAt: DateTime.now(),
      ),
    ];

    // Insert all default tasks
    for (final task in defaultTasks) {
      await _repository.createTask(task);
    }
  }
}

import 'dart:io' show Directory, Platform;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/constants/app_constants.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB(AppConstants.databaseName);
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    // Initialize FFI for desktop platforms
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final String path = join(appDocDir.path, filePath);
    
    return await openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Study Sessions Table
    await db.execute('''
      CREATE TABLE study_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        start_time INTEGER NOT NULL,
        end_time INTEGER,
        duration_minutes INTEGER,
        planned_duration_minutes INTEGER NOT NULL,
        break_duration_minutes INTEGER NOT NULL,
        status TEXT NOT NULL,
        focus_score REAL,
        distraction_count INTEGER DEFAULT 0,
        app_switch_count INTEGER DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');

    // App Usage Records Table
    await db.execute('''
      CREATE TABLE app_usage_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id INTEGER NOT NULL,
        package_name TEXT NOT NULL,
        app_name TEXT,
        category TEXT,
        start_time INTEGER NOT NULL,
        end_time INTEGER,
        duration_seconds INTEGER,
        is_distraction INTEGER DEFAULT 0,
        FOREIGN KEY (session_id) REFERENCES study_sessions (id) ON DELETE CASCADE
      )
    ''');

    // Focus Metrics Table
    await db.execute('''
      CREATE TABLE focus_metrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        total_study_minutes INTEGER DEFAULT 0,
        total_break_minutes INTEGER DEFAULT 0,
        focus_index REAL DEFAULT 0,
        distraction_count INTEGER DEFAULT 0,
        app_switch_count INTEGER DEFAULT 0,
        session_count INTEGER DEFAULT 0,
        anomaly_score REAL,
        lstm_prediction REAL,
        created_at INTEGER NOT NULL
      )
    ''');

    // App Classifications Table
    await db.execute('''
      CREATE TABLE app_classifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        package_name TEXT NOT NULL UNIQUE,
        app_name TEXT,
        category TEXT NOT NULL,
        is_auto_detected INTEGER DEFAULT 1,
        last_used INTEGER,
        usage_count INTEGER DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');

    // User Preferences Table
    await db.execute('''
      CREATE TABLE user_preferences (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    // Allowed Apps Table (for app blocking whitelist)
    await db.execute('''
      CREATE TABLE allowed_apps (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        app_name TEXT NOT NULL,
        package_name TEXT NOT NULL UNIQUE,
        executable_path TEXT,
        is_allowed INTEGER DEFAULT 1,
        created_at INTEGER NOT NULL
      )
    ''');

    // Blocked Apps Table (for user-configured app blocking)
    await db.execute('''
      CREATE TABLE blocked_apps (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        package_name TEXT NOT NULL UNIQUE,
        app_name TEXT NOT NULL,
        icon_path TEXT,
        is_blocked INTEGER NOT NULL DEFAULT 1,
        category TEXT,
        created_at INTEGER NOT NULL
      )
    ''');

    // Create indexes for better query performance
    await db.execute('CREATE INDEX idx_session_start_time ON study_sessions(start_time)');
    await db.execute('CREATE INDEX idx_app_usage_session ON app_usage_records(session_id)');
    await db.execute('CREATE INDEX idx_focus_metrics_date ON focus_metrics(date)');
    await db.execute('CREATE INDEX idx_blocked_apps_package ON blocked_apps(package_name)');
    await db.execute('CREATE INDEX idx_blocked_apps_category ON blocked_apps(category)');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    // Handle database migrations here
    if (oldVersion < 2) {
      // Add allowed_apps table for app blocking feature
      await db.execute('''
        CREATE TABLE allowed_apps (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          app_name TEXT NOT NULL,
          package_name TEXT NOT NULL UNIQUE,
          executable_path TEXT,
          is_allowed INTEGER DEFAULT 1,
          created_at INTEGER NOT NULL
        )
      ''');
    }
    
    if (oldVersion < 3) {
      // Add distraction_events table for behavioral analysis
      await db.execute('''
        CREATE TABLE distraction_events (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          session_id INTEGER NOT NULL,
          app_name TEXT NOT NULL,
          timestamp INTEGER NOT NULL,
          duration_seconds INTEGER DEFAULT 0,
          FOREIGN KEY (session_id) REFERENCES study_sessions (id) ON DELETE CASCADE
        )
      ''');
      
      // Create indexes for better query performance
      await db.execute('CREATE INDEX idx_distraction_timestamp ON distraction_events(timestamp)');
      await db.execute('CREATE INDEX idx_distraction_session ON distraction_events(session_id)');
    }
    
    if (oldVersion < 4) {
      // Add tasks table for task management feature
      await db.execute('''
        CREATE TABLE tasks (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          description TEXT,
          is_completed INTEGER DEFAULT 0,
          points INTEGER DEFAULT 10,
          created_at TEXT NOT NULL,
          completed_at TEXT,
          session_id INTEGER,
          FOREIGN KEY (session_id) REFERENCES study_sessions (id) ON DELETE SET NULL
        )
      ''');
      
      // Create indexes for better query performance
      await db.execute('CREATE INDEX idx_tasks_created ON tasks(created_at)');
      await db.execute('CREATE INDEX idx_tasks_completed ON tasks(is_completed)');
      await db.execute('CREATE INDEX idx_tasks_session ON tasks(session_id)');
    }
    
    if (oldVersion < 5) {
      // Add reminders table for custom study reminders
      await db.execute('''
        CREATE TABLE reminders (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          description TEXT,
          scheduled_time INTEGER NOT NULL,
          is_enabled INTEGER DEFAULT 1,
          repeat_days TEXT NOT NULL,
          notify_early INTEGER DEFAULT 1,
          last_notified INTEGER,
          created_at TEXT NOT NULL
        )
      ''');
      
      await db.execute('CREATE INDEX idx_reminder_time ON reminders(scheduled_time)');
      await db.execute('CREATE INDEX idx_reminder_enabled ON reminders(is_enabled)');
    }
    
    if (oldVersion < 6) {
      // Add usage_intents table for ML training data
      await db.execute('''
        CREATE TABLE usage_intents (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          package_name TEXT NOT NULL,
          app_name TEXT,
          duration_seconds INTEGER NOT NULL,
          during_study_session INTEGER DEFAULT 0,
          open_count_last_hour INTEGER DEFAULT 0,
          time_of_day INTEGER NOT NULL,
          user_intent TEXT NOT NULL,
          ml_predicted_score REAL,
          timestamp INTEGER NOT NULL
        )
      ''');
      
      await db.execute('CREATE INDEX idx_intent_package ON usage_intents(package_name)');
      await db.execute('CREATE INDEX idx_intent_timestamp ON usage_intents(timestamp)');
    }
    
    if (oldVersion < 7) {
      // Add blocked_apps table for user-configured app blocking
      await db.execute('''
        CREATE TABLE blocked_apps (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          package_name TEXT NOT NULL UNIQUE,
          app_name TEXT NOT NULL,
          icon_path TEXT,
          is_blocked INTEGER NOT NULL DEFAULT 1,
          category TEXT,
          created_at INTEGER NOT NULL
        )
      ''');
      
      await db.execute('CREATE INDEX idx_blocked_apps_package ON blocked_apps(package_name)');
      await db.execute('CREATE INDEX idx_blocked_apps_category ON blocked_apps(category)');
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    await db.close();
  }

  Future<void> deleteDatabase() async {
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final String path = join(appDocDir.path, AppConstants.databaseName);
    await databaseFactory.deleteDatabase(path);
    _database = null;
  }
}

import 'package:path/path.dart';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  DatabaseHelper._internal() {
    // Enable FFI factory on desktop platforms
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  static final DatabaseHelper instance = DatabaseHelper._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = join(await getDatabasesPath(), 'asthma.db');

    return openDatabase(
      dbPath,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE readings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            temperature REAL NOT NULL,
            humidity REAL NOT NULL,
            flex REAL NOT NULL,
            sound REAL NOT NULL,
            timestamp TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE offline_queue (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            endpoint TEXT NOT NULL,
            method TEXT NOT NULL,
            payload TEXT NOT NULL,
            created_at TEXT NOT NULL DEFAULT (DATETIME('now'))
          )
        ''');

        // Daily statistics table
        await db.execute('''
          CREATE TABLE daily_stats (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT NOT NULL,
            stat_date TEXT NOT NULL,
            avg_bpm REAL,
            min_bpm REAL,
            max_bpm REAL,
            avg_spo2 REAL,
            min_spo2 REAL,
            max_spo2 REAL,
            avg_breathing_rate REAL,
            min_breathing_rate REAL,
            max_breathing_rate REAL,
            avg_peak_flow REAL,
            min_peak_flow REAL,
            max_peak_flow REAL,
            cough_count INTEGER DEFAULT 0,
            readings_count INTEGER DEFAULT 0,
            created_at TEXT NOT NULL,
            UNIQUE(user_id, stat_date)
          )
        ''');

        // Weekly statistics table
        await db.execute('''
          CREATE TABLE weekly_stats (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT NOT NULL,
            week_start TEXT NOT NULL,
            week_end TEXT NOT NULL,
            avg_bpm REAL,
            min_bpm REAL,
            max_bpm REAL,
            avg_spo2 REAL,
            min_spo2 REAL,
            max_spo2 REAL,
            avg_breathing_rate REAL,
            min_breathing_rate REAL,
            max_breathing_rate REAL,
            avg_peak_flow REAL,
            min_peak_flow REAL,
            max_peak_flow REAL,
            cough_count INTEGER DEFAULT 0,
            readings_count INTEGER DEFAULT 0,
            yellow_alert_count INTEGER DEFAULT 0,
            red_alert_count INTEGER DEFAULT 0,
            created_at TEXT NOT NULL,
            UNIQUE(user_id, week_start)
          )
        ''');

        // Monthly statistics table
        await db.execute('''
          CREATE TABLE monthly_stats (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT NOT NULL,
            month_year TEXT NOT NULL,
            avg_bpm REAL,
            min_bpm REAL,
            max_bpm REAL,
            avg_spo2 REAL,
            min_spo2 REAL,
            max_spo2 REAL,
            avg_breathing_rate REAL,
            min_breathing_rate REAL,
            max_breathing_rate REAL,
            avg_peak_flow REAL,
            min_peak_flow REAL,
            max_peak_flow REAL,
            cough_count INTEGER DEFAULT 0,
            readings_count INTEGER DEFAULT 0,
            yellow_alert_count INTEGER DEFAULT 0,
            red_alert_count INTEGER DEFAULT 0,
            best_day_date TEXT,
            worst_day_date TEXT,
            created_at TEXT NOT NULL,
            UNIQUE(user_id, month_year)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Preserve existing readings; add offline_queue if missing.
        if (oldVersion < 2) {
          await db.execute('DROP TABLE IF EXISTS readings');
          await db.execute('''
            CREATE TABLE readings (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              temperature REAL NOT NULL,
              humidity REAL NOT NULL,
              flex REAL NOT NULL,
              sound REAL NOT NULL,
              timestamp TEXT NOT NULL
            )
          ''');
        }

        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS offline_queue (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              endpoint TEXT NOT NULL,
              method TEXT NOT NULL,
              payload TEXT NOT NULL,
              created_at TEXT NOT NULL DEFAULT (DATETIME('now'))
            )
          ''');
        }

        if (oldVersion < 5) {
          // Create new statistics tables
          await db.execute('''
            CREATE TABLE IF NOT EXISTS daily_stats (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id TEXT NOT NULL,
              stat_date TEXT NOT NULL,
              avg_bpm REAL,
              min_bpm REAL,
              max_bpm REAL,
              avg_spo2 REAL,
              min_spo2 REAL,
              max_spo2 REAL,
              avg_breathing_rate REAL,
              min_breathing_rate REAL,
              max_breathing_rate REAL,
              avg_peak_flow REAL,
              min_peak_flow REAL,
              max_peak_flow REAL,
              cough_count INTEGER DEFAULT 0,
              readings_count INTEGER DEFAULT 0,
              created_at TEXT NOT NULL,
              UNIQUE(user_id, stat_date)
            )
          ''');

          await db.execute('''
            CREATE TABLE IF NOT EXISTS weekly_stats (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id TEXT NOT NULL,
              week_start TEXT NOT NULL,
              week_end TEXT NOT NULL,
              avg_bpm REAL,
              min_bpm REAL,
              max_bpm REAL,
              avg_spo2 REAL,
              min_spo2 REAL,
              max_spo2 REAL,
              avg_breathing_rate REAL,
              min_breathing_rate REAL,
              max_breathing_rate REAL,
              avg_peak_flow REAL,
              min_peak_flow REAL,
              max_peak_flow REAL,
              cough_count INTEGER DEFAULT 0,
              readings_count INTEGER DEFAULT 0,
              yellow_alert_count INTEGER DEFAULT 0,
              red_alert_count INTEGER DEFAULT 0,
              created_at TEXT NOT NULL,
              UNIQUE(user_id, week_start)
            )
          ''');

          await db.execute('''
            CREATE TABLE IF NOT EXISTS monthly_stats (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id TEXT NOT NULL,
              month_year TEXT NOT NULL,
              avg_bpm REAL,
              min_bpm REAL,
              max_bpm REAL,
              avg_spo2 REAL,
              min_spo2 REAL,
              max_spo2 REAL,
              avg_breathing_rate REAL,
              min_breathing_rate REAL,
              max_breathing_rate REAL,
              avg_peak_flow REAL,
              min_peak_flow REAL,
              max_peak_flow REAL,
              cough_count INTEGER DEFAULT 0,
              readings_count INTEGER DEFAULT 0,
              yellow_alert_count INTEGER DEFAULT 0,
              red_alert_count INTEGER DEFAULT 0,
              best_day_date TEXT,
              worst_day_date TEXT,
              created_at TEXT NOT NULL,
              UNIQUE(user_id, month_year)
            )
          ''');
        }
      },
    );
  }

  Future<int> insertReading({
    required double temperature,
    required double humidity,
    required double flex,
    required double sound,
    required DateTime timestamp,
  }) async {
    final db = await database;
    return db.insert('readings', {
      'temperature': temperature,
      'humidity': humidity,
      'flex': flex,
      'sound': sound,
      'timestamp': timestamp.toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> recentReadings({int limit = 50}) async {
    final db = await database;
    return db.query(
      'readings',
      orderBy: 'timestamp DESC',
      limit: limit,
    );
  }

  Future<void> clearReadings() async {
    final db = await database;
    await db.delete('readings');
  }

  // ========================= OFFLINE QUEUE =========================
  Future<int> enqueueRequest({
    required String endpoint,
    required String method,
    required String payload,
  }) async {
    final db = await database;
    return db.insert('offline_queue', {
      'endpoint': endpoint,
      'method': method,
      'payload': payload,
    });
  }

  Future<List<Map<String, dynamic>>> pendingRequests({int limit = 50}) async {
    final db = await database;
    return db.query(
      'offline_queue',
      orderBy: 'id ASC',
      limit: limit,
    );
  }

  Future<void> deleteRequest(int id) async {
    final db = await database;
    await db.delete('offline_queue', where: 'id = ?', whereArgs: [id]);
  }

  // ========================= DAILY STATS =========================
  Future<int> insertDailyStats(Map<String, dynamic> stats) async {
    final db = await database;
    return db.insert(
      'daily_stats',
      stats,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getDailyStats({
    required String userId,
    int limit = 30,
  }) async {
    final db = await database;
    return db.query(
      'daily_stats',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'stat_date DESC',
      limit: limit,
    );
  }

  Future<Map<String, dynamic>?> getDailyStatByDate({
    required String userId,
    required String date,
  }) async {
    final db = await database;
    final results = await db.query(
      'daily_stats',
      where: 'user_id = ? AND stat_date = ?',
      whereArgs: [userId, date],
    );
    return results.isNotEmpty ? results.first : null;
  }

  // ========================= WEEKLY STATS =========================
  Future<int> insertWeeklyStats(Map<String, dynamic> stats) async {
    final db = await database;
    return db.insert(
      'weekly_stats',
      stats,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getWeeklyStats({
    required String userId,
    int limit = 12,
  }) async {
    final db = await database;
    return db.query(
      'weekly_stats',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'week_start DESC',
      limit: limit,
    );
  }

  // ========================= MONTHLY STATS =========================
  Future<int> insertMonthlyStats(Map<String, dynamic> stats) async {
    final db = await database;
    return db.insert(
      'monthly_stats',
      stats,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getMonthlyStats({
    required String userId,
    int limit = 12,
  }) async {
    final db = await database;
    return db.query(
      'monthly_stats',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'month_year DESC',
      limit: limit,
    );
  }
}

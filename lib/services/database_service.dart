import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/tracking_model.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  /// Thread-safe database getter
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tracking_sessions.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tracking_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        status TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT,
        duration INTEGER,
        is_active INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE activity_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        activity TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT,
        duration INTEGER,
        is_active INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE route_points (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        speed REAL NOT NULL,
        heading REAL NOT NULL,
        timestamp TEXT NOT NULL
      )
    ''');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE activity_sessions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          activity TEXT NOT NULL,
          start_time TEXT NOT NULL,
          end_time TEXT,
          duration INTEGER,
          is_active INTEGER NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE route_points (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          latitude REAL NOT NULL,
          longitude REAL NOT NULL,
          speed REAL NOT NULL,
          heading REAL NOT NULL,
          timestamp TEXT NOT NULL
        )
      ''');
    }
  }

  // --- CONNECTIVITY TRACKING SESSIONS ---

  Future<int> insertSession(TrackingSession session) async {
    final db = await database;
    
    // Prevent duplicate active sessions for connectivity
    final active = await getActiveSession();
    if (active != null) {
      if (active.status == session.status) {
        // Status is same, return existing id
        return active.id!;
      }
      // If status is different, close it first
      await closeActiveSession(session.startTime);
    }
    
    return await db.insert('tracking_sessions', session.toMap());
  }

  Future<int> updateSession(TrackingSession session) async {
    final db = await database;
    return await db.update(
      'tracking_sessions',
      session.toMap(),
      where: 'id = ?',
      whereArgs: [session.id],
    );
  }

  Future<TrackingSession?> getActiveSession() async {
    final db = await database;
    final maps = await db.query(
      'tracking_sessions',
      where: 'is_active = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return TrackingSession.fromMap(maps.first);
    }
    return null;
  }

  Future<List<TrackingSession>> getAllSessions() async {
    final db = await database;
    final result = await db.query('tracking_sessions', orderBy: 'start_time DESC');
    return result.map((json) => TrackingSession.fromMap(json)).toList();
  }

  Future<void> closeActiveSession(String endTimeIso) async {
    final active = await getActiveSession();
    if (active != null) {
      final startTime = DateTime.parse(active.startTime);
      final endTime = DateTime.parse(endTimeIso);
      final durationSeconds = endTime.difference(startTime).inSeconds;

      final updated = active.copyWith(
        endTime: endTimeIso,
        duration: durationSeconds >= 0 ? durationSeconds : 0,
        isActive: false,
      );

      await updateSession(updated);
    }
  }

  Future<void> clearAllSessions() async {
    final db = await database;
    await db.delete('tracking_sessions');
  }

  // --- ACTIVITY SESSIONS ---

  Future<int> insertActivitySession(ActivitySession session) async {
    final db = await database;
    return await db.insert('activity_sessions', session.toMap());
  }

  Future<int> updateActivitySession(ActivitySession session) async {
    final db = await database;
    return await db.update(
      'activity_sessions',
      session.toMap(),
      where: 'id = ?',
      whereArgs: [session.id],
    );
  }

  Future<ActivitySession?> getActiveActivitySession() async {
    final db = await database;
    final maps = await db.query(
      'activity_sessions',
      where: 'is_active = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return ActivitySession.fromMap(maps.first);
    }
    return null;
  }

  Future<List<ActivitySession>> getAllActivitySessions() async {
    final db = await database;
    final result = await db.query('activity_sessions', orderBy: 'start_time DESC');
    return result.map((json) => ActivitySession.fromMap(json)).toList();
  }

  Future<void> closeActiveActivitySession(String endTimeIso) async {
    final active = await getActiveActivitySession();
    if (active != null) {
      final startTime = DateTime.parse(active.startTime);
      final endTime = DateTime.parse(endTimeIso);
      final durationSeconds = endTime.difference(startTime).inSeconds;

      final updated = active.copyWith(
        endTime: endTimeIso,
        duration: durationSeconds >= 0 ? durationSeconds : 0,
        isActive: false,
      );

      await updateActivitySession(updated);
    }
  }

  /// Manages activity transitions thread-safely, avoiding duplicate states.
  Future<void> handleActivityChange(String newActivity) async {
    final active = await getActiveActivitySession();
    final now = DateTime.now().toIso8601String();

    if (active != null) {
      if (active.activity == newActivity) {
        // Activity is exactly the same, avoid duplicates or starting a new session
        return;
      }
      // Finish old activity session
      await closeActiveActivitySession(now);
    }

    // Launch a new activity session
    final newSession = ActivitySession(
      activity: newActivity,
      startTime: now,
      isActive: true,
    );
    await insertActivitySession(newSession);
  }

  Future<void> clearAllActivitySessions() async {
    final db = await database;
    await db.delete('activity_sessions');
  }

  // --- ROUTE POINTS ---

  Future<int> insertRoutePoint(RoutePoint point) async {
    final db = await database;
    return await db.insert('route_points', point.toMap());
  }

  Future<List<RoutePoint>> getAllRoutePoints() async {
    final db = await database;
    final result = await db.query('route_points', orderBy: 'timestamp ASC');
    return result.map((json) => RoutePoint.fromMap(json)).toList();
  }

  Future<void> clearAllRoutePoints() async {
    final db = await database;
    await db.delete('route_points');
  }
}

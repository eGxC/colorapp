import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;
import '../models/models.dart';
import '../../core/constants/app_constants.dart';

/// Local storage service using SQLite
class StorageService {
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = path.join(dbPath, AppConstants.dbName);

    return await openDatabase(
      fullPath,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE creations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        original_path TEXT NOT NULL,
        converted_path TEXT NOT NULL,
        style TEXT NOT NULL,
        type TEXT NOT NULL,
        created_at TEXT NOT NULL,
        coloring_data TEXT,
        colored_path TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_creations_type ON creations(type)
    ''');

    await db.execute('''
      CREATE INDEX idx_creations_created_at ON creations(created_at)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle migrations here
  }

  /// Insert a new creation
  Future<int> insertCreation(CreationModel creation) async {
    final db = await database;
    return await db.insert(
      'creations',
      creation.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Update an existing creation
  Future<int> updateCreation(CreationModel creation) async {
    final db = await database;
    return await db.update(
      'creations',
      creation.toJson(),
      where: 'id = ?',
      whereArgs: [creation.id],
    );
  }

  /// Delete a creation
  Future<int> deleteCreation(int id) async {
    final db = await database;
    return await db.delete(
      'creations',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Get all creations
  Future<List<CreationModel>> getAllCreations() async {
    final db = await database;
    final maps = await db.query(
      'creations',
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => CreationModel.fromJson(map)).toList();
  }

  /// Get creations by type
  Future<List<CreationModel>> getCreationsByType(CreationType type) async {
    final db = await database;
    final maps = await db.query(
      'creations',
      where: 'type = ?',
      whereArgs: [type.name],
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => CreationModel.fromJson(map)).toList();
  }

  /// Get a single creation by ID
  Future<CreationModel?> getCreation(int id) async {
    final db = await database;
    final maps = await db.query(
      'creations',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return CreationModel.fromJson(maps.first);
  }

  /// Get recent creations
  Future<List<CreationModel>> getRecentCreations({int limit = 10}) async {
    final db = await database;
    final maps = await db.query(
      'creations',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return maps.map((map) => CreationModel.fromJson(map)).toList();
  }

  /// Get creation count
  Future<int> getCreationCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM creations');
    return result.first['count'] as int;
  }

  /// Update coloring data for a creation
  Future<void> updateColoringData(int id, String coloringData) async {
    final db = await database;
    await db.update(
      'creations',
      {'coloring_data': coloringData},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Update colored path for a creation
  Future<void> updateColoredPath(int id, String coloredPath) async {
    final db = await database;
    await db.update(
      'creations',
      {'colored_path': coloredPath},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Close database
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}

/// Provider for storage service
final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

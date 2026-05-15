import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/job.dart';

class JobService {
  static Database? _db;
  static const _dbName = 'fieldflow.db';
  static const _version = 1;
  static const _table = 'jobs';

  static Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    return openDatabase(
      path,
      version: _version,
      onCreate: (db, version) => db.execute('''
        CREATE TABLE $_table (
          id           TEXT PRIMARY KEY,
          raw_input    TEXT NOT NULL,
          title        TEXT NOT NULL,
          location     TEXT NOT NULL,
          summary      TEXT NOT NULL,
          issues_found TEXT NOT NULL,
          recommended_actions TEXT NOT NULL,
          follow_up_message   TEXT NOT NULL,
          priority     INTEGER NOT NULL DEFAULT 2,
          status       INTEGER NOT NULL DEFAULT 0,
          job_type     INTEGER NOT NULL DEFAULT 5,
          created_at   TEXT NOT NULL,
          from_voice   INTEGER NOT NULL DEFAULT 0
        )
      '''),
    );
  }

  static Future<void> saveJob(Job job) async {
    final db = await database;
    await db.insert(
      _table,
      job.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<void> updateJob(Job job) async {
    final db = await database;
    await db.update(
      _table,
      job.toMap(),
      where: 'id = ?',
      whereArgs: [job.id],
    );
  }

  static Future<void> deleteJob(String id) async {
    final db = await database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<Job>> getAllJobs() async {
    final db = await database;
    final maps = await db.query(_table, orderBy: 'created_at DESC');
    return maps.map(Job.fromMap).toList();
  }

  static Future<Job?> getJob(String id) async {
    final db = await database;
    final maps = await db.query(_table, where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Job.fromMap(maps.first);
  }

  static Future<List<Job>> searchJobs(String query) async {
    final db = await database;
    final q = '%${query.toLowerCase()}%';
    final maps = await db.query(
      _table,
      where: 'LOWER(title) LIKE ? OR LOWER(location) LIKE ? OR LOWER(summary) LIKE ?',
      whereArgs: [q, q, q],
      orderBy: 'created_at DESC',
    );
    return maps.map(Job.fromMap).toList();
  }

  static Future<int> getJobCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) FROM $_table');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}

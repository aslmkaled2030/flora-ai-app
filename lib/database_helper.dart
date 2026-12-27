import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'MyGarden.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('flora.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    // جدول النباتات
    await db.execute('''
      CREATE TABLE plants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        image TEXT NOT NULL,
        notes TEXT,
        watering_schedule TEXT,
        location TEXT,
        watering TEXT,
        light TEXT,
        fertilizing TEXT,
        soil TEXT,
        humidity TEXT
      )
    ''');

    // جدول السجلات الصحية
    await db.execute('''
      CREATE TABLE health_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plant_id INTEGER NOT NULL,
        disease TEXT NOT NULL,
        treatment TEXT NOT NULL,
        date TEXT NOT NULL,
        has_disease INTEGER NOT NULL,
        FOREIGN KEY (plant_id) REFERENCES plants (id) ON DELETE CASCADE
      )
    ''');
  }

  // ── Plants CRUD ──────────────────────────────

  Future<int> insertPlant(plant p) async {
    final db = await database;
    return await db.insert('plants', {
      'name': p.name,
      'image': p.image,
      'notes': p.notes,
      'watering_schedule': p.wateringSchedule,
      'location': p.location,
      'watering': p.watering,
      'light': p.light,
      'fertilizing': p.fertilizing,
      'soil': p.soil,
      'humidity': p.humidity,
    });
  }

  Future<List<plant>> getAllPlants() async {
    final db = await database;
    final plantRows = await db.query('plants');
    final List<plant> result = [];

    for (final row in plantRows) {
      final id = row['id'] as int;
      final recordRows = await db.query(
        'health_records',
        where: 'plant_id = ?',
        whereArgs: [id],
      );

      final records = recordRows.map((r) => HealthRecord(
        id: r['id'] as int,
        disease: r['disease'] as String,
        treatment: r['treatment'] as String,
        date: DateTime.parse(r['date'] as String),
        hasDisease: (r['has_disease'] as int) == 1,
      )).toList();

      final p = plant(
        id: id,
        image: row['image'] as String,
        name: row['name'] as String,
        notes: row['notes'] as String?,
        wateringSchedule: row['watering_schedule'] as String?,
        location: row['location'] as String?,
        watering: row['watering'] as String?,
        light: row['light'] as String?,
        fertilizing: row['fertilizing'] as String?,
        soil: row['soil'] as String?,
        humidity: row['humidity'] as String?,
        healthRecords: records,
      );
      result.add(p);
    }
    return result;
  }

  Future<void> updatePlant(plant p) async {
    final db = await database;
    await db.update(
      'plants',
      {
        'name': p.name,
        'image': p.image,
        'notes': p.notes,
        'watering_schedule': p.wateringSchedule,
        'location': p.location,
        'watering': p.watering,
        'light': p.light,
        'fertilizing': p.fertilizing,
        'soil': p.soil,
        'humidity': p.humidity,
      },
      where: 'id = ?',
      whereArgs: [p.id],
    );
  }

  Future<void> deletePlant(int id) async {
    final db = await database;
    await db.delete('plants', where: 'id = ?', whereArgs: [id]);
  }

  // ── Health Records CRUD ──────────────────────

  Future<int> insertHealthRecord(int plantId, HealthRecord record) async {
    final db = await database;
    return await db.insert('health_records', {
      'plant_id': plantId,
      'disease': record.disease,
      'treatment': record.treatment,
      'date': record.date.toIso8601String(),
      'has_disease': record.hasDisease ? 1 : 0,
    });
  }

  Future<void> deleteHealthRecord(int id) async {
    final db = await database;
    await db.delete('health_records', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAllHealthRecords() async {
    final db = await database;
    await db.delete('health_records');
  }
}
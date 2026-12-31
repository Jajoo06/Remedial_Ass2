import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/laporan.dart';
import '../models/sensor.dart';
import '../models/user.dart';


class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'agrisense.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE session (
            id INTEGER PRIMARY KEY,
            token TEXT NOT NULL,
            user_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            email TEXT NOT NULL,
            role TEXT,
            login_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE sensor (
            id INTEGER PRIMARY KEY,
            nama_sensor TEXT NOT NULL,
            jenis_sensor TEXT NOT NULL,
            lokasi_lahan TEXT NOT NULL,
            deskripsi TEXT,
            ambang_batas INTEGER,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE laporan (
            id INTEGER PRIMARY KEY,
            user_id INTEGER NOT NULL,
            sensor_id INTEGER NOT NULL,
            deskripsi_laporan TEXT NOT NULL,
            nama_file TEXT,
            file_url TEXT,
            sensor_nama TEXT,
            sensor_lokasi TEXT,
            user_name TEXT,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
  }


  Future<void> saveSession(String token, User user) async {
    final db = await database;
    await db.insert(
      'session',
      {
        'id': 1,
        'token': token,
        ...user.toMap(),
        'login_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> getSession() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return {
      'token': row['token'] as String,
      'user': User.fromMap(row),
      'login_at': row['login_at'] as String,
    };
  }

  Future<String?> getToken() async {
    final db = await database;
    final rows = await db.query(
      'session',
      columns: ['token'],
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['token'] as String;
  }

  Future<User?> getSessionUser() async {
    final session = await getSession();
    return session?['user'] as User?;
  }

  Future<void> updateSessionUser(User user) async {
    final db = await database;
    await db.update(
      'session',
      user.toMap(),
      where: 'id = 1',
    );
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('session');
      await txn.delete('laporan');
    });
  }


  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> saveLastSync(DateTime time) async {
    await saveSetting('last_sync', time.toIso8601String());
  }

  Future<DateTime?> getLastSync() async {
    final val = await getSetting('last_sync');
    if (val == null) return null;
    return DateTime.tryParse(val);
  }


  Future<void> saveSensor(List<Sensor> sensors) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('sensor');
      for (final s in sensors) {
        await txn.insert(
          'sensor',
          s.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<Sensor>> getSensor() async {
    final db = await database;
    final rows = await db.query('sensor', orderBy: 'id DESC');
    return rows.map((row) => Sensor.fromMap(row)).toList();
  }

  Future<void> updateSensor(Sensor sensor) async {
    final db = await database;
    await db.update(
      'sensor',
      sensor.toMap(),
      where: 'id = ?',
      whereArgs: [sensor.id],
    );
  }

  Future<void> deleteSensor(int id) async {
    final db = await database;
    await db.delete('sensor', where: 'id = ?', whereArgs: [id]);
  }


  Future<void> saveLaporan(List<Laporan> list) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('laporan');
      for (final item in list) {
        await txn.insert(
          'laporan',
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<Laporan>> getLaporan() async {
    final db = await database;
    final rows = await db.query('laporan', orderBy: 'id DESC');
    return rows.map((row) => Laporan.fromMap(row)).toList();
  }

  Future<void> updateLaporan(Laporan laporan) async {
    final db = await database;
    await db.update(
      'laporan',
      laporan.toMap(),
      where: 'id = ?',
      whereArgs: [laporan.id],
    );
  }

  Future<void> deleteLaporan(int id) async {
    final db = await database;
    await db.delete('laporan', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearLaporan() async {
    final db = await database;
    await db.delete('laporan');
  }
}

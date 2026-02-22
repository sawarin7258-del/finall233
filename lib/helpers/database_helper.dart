import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static Database? _db;
  static const int _dbVersion = 2;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  /// Check if database file exists
  Future<bool> databaseExists() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'election.db');
    return File(path).exists();
  }

  /// Delete database file (for debugging)
  Future<void> deleteDatabaseFile() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'election.db');
    if (await File(path).exists()) {
      await deleteDatabase(path);
      print("Database deleted");
    }
  }

  Future<Database> _init() async {
    final path = join(await getDatabasesPath(), 'election.db');

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await db.execute("DROP TABLE IF EXISTS incident_report");
    await db.execute("DROP TABLE IF EXISTS polling_station");
    await db.execute("DROP TABLE IF EXISTS violation_type");

    await _onCreate(db, newVersion);
  }

  Future<void> _onCreate(Database db, int v) async {
    await db.execute('''
      CREATE TABLE polling_station(
        station_id INTEGER PRIMARY KEY,
        station_name TEXT,
        zone TEXT,
        province TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE violation_type(
        type_id INTEGER PRIMARY KEY,
        type_name TEXT,
        severity TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE incident_report(
        report_id INTEGER PRIMARY KEY AUTOINCREMENT,
        station_id INTEGER,
        type_id INTEGER,
        reporter_name TEXT,
        description TEXT,
        evidence_photo TEXT,
        timestamp TEXT,
        ai_result TEXT,
        ai_confidence REAL
      )
    ''');

    // Insert polling stations
    await db.insert("polling_station", {
      "station_id": 101,
      "station_name": "โรงเรียนวัดพระมหาธาตุ",
      "zone": "เขต 1",
      "province": "นครศรีธรรมราช"
    });
    await db.insert("polling_station", {
      "station_id": 102,
      "station_name": "เต็นท์หน้าตลาดท่าวัง",
      "zone": "เขต 1",
      "province": "นครศรีธรรมราช"
    });
    await db.insert("polling_station", {
      "station_id": 103,
      "station_name": "ศาลากลางหมู่บ้านคีรีวง",
      "zone": "เขต 2",
      "province": "นครศรีธรรมราช"
    });
    await db.insert("polling_station", {
      "station_id": 104,
      "station_name": "หอประชุมอำเภอทุ่งสง",
      "zone": "เขต 3",
      "province": "นครศรีธรรมราช"
    });

    // Insert violation types
    await db.insert("violation_type", {
      "type_id": 1,
      "type_name": "ซื้อสิทธิ์ขายเสียง",
      "severity": "High"
    });
    await db.insert("violation_type", {
      "type_id": 2,
      "type_name": "ขนคนไปลงคะแนน",
      "severity": "High"
    });
    await db.insert("violation_type", {
      "type_id": 3,
      "type_name": "หาเสียงเกินเวลา",
      "severity": "Medium"
    });
    await db.insert("violation_type", {
      "type_id": 4,
      "type_name": "ทำลายป้ายหาเสียง",
      "severity": "Low"
    });
    await db.insert("violation_type", {
      "type_id": 5,
      "type_name": "เจ้าหน้าที่วางตัวไม่เป็นกลาง",
      "severity": "High"
    });

    // Insert sample reports
    await db.insert("incident_report", {
      "station_id": 101,
      "type_id": 1,
      "reporter_name": "พลเมืองดี 01",
      "description": "พบเห็นการแจกเงินบริเวณหน้าหน่วย",
      "timestamp": "2026-02-08 09:30:00",
      "ai_result": "Money",
      "ai_confidence": 0.95
    });

    await db.insert("incident_report", {
      "station_id": 102,
      "type_id": 3,
      "reporter_name": "สมชาย ใจกล้า",
      "description": "มีการเปิดรถแห่เสียงดังรบกวน",
      "timestamp": "2026-02-08 10:15:00",
      "ai_result": "Crowd",
      "ai_confidence": 0.75
    });

    await db.insert("incident_report", {
      "station_id": 103,
      "type_id": 5,
      "reporter_name": "Anonymous",
      "description": "เจ้าหน้าที่พูดจาชี้นำผู้ลงคะแนน",
      "timestamp": "2026-02-08 11:00:00",
      "ai_result": null,
      "ai_confidence": 0.0
    });
  }

  // ================= Queries =================

  Future<int> countReports() async {
    final db = await database;
    final r =
        await db.rawQuery("SELECT COUNT(*) as total FROM incident_report");
    return Sqflite.firstIntValue(r) ?? 0;
  }

  Future<List<Map<String, dynamic>>> top3() async {
    final db = await database;
    return db.rawQuery('''
      SELECT p.station_name, COUNT(i.report_id) as total
      FROM incident_report i
      JOIN polling_station p ON i.station_id = p.station_id
      GROUP BY i.station_id
      ORDER BY total DESC
      LIMIT 3
    ''');
  }

  Future<List<Map<String, dynamic>>> getAllStations() async {
    final db = await database;
    return db.query("polling_station");
  }

  Future<List<Map<String, dynamic>>> getAllViolationTypes() async {
    final db = await database;
    return db.query("violation_type");
  }

  Future<List<Map<String, dynamic>>> getAllIncidents() async {
    final db = await database;
    return db.rawQuery('''
      SELECT i.*, p.station_name, v.type_name, v.severity
      FROM incident_report i
      JOIN polling_station p ON i.station_id = p.station_id
      JOIN violation_type v ON i.type_id = v.type_id
      ORDER BY i.timestamp DESC
    ''');
  }

  Future<int> countIncidentsForStation(int stationId) async {
    final db = await database;
    final r = await db.rawQuery(
        "SELECT COUNT(*) as total FROM incident_report WHERE station_id=?",
        [stationId]);
    return Sqflite.firstIntValue(r) ?? 0;
  }

  Future<List<Map<String, dynamic>>> searchIncidents(
      String text, String severity) async {
    final db = await database;
    return db.rawQuery('''
      SELECT i.*, p.station_name, v.type_name, v.severity
      FROM incident_report i
      JOIN violation_type v ON i.type_id = v.type_id
      JOIN polling_station p ON i.station_id = p.station_id
      WHERE (i.reporter_name LIKE ? OR i.description LIKE ?)
      AND (? = '' OR v.severity LIKE ?)
      ORDER BY i.timestamp DESC
    ''', [
      "%$text%",
      "%$text%",
      severity,
      "%$severity%",
    ]);
  }
}

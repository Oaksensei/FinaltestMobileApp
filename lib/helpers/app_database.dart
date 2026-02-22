//จัดการ SQLite 

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class Appdatabase {
  Appdatabase._();
  static final Appdatabase instance = Appdatabase._();

  static const String _dbName = 'election_watch.db';
  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    final path = await _databasePath();
    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await _createTables(db);
      },
    );
    return _database!;
  }

  Future<String> _databasePath() async {
    final dbDir = await getDatabasesPath();
    return p.join(dbDir, _dbName);
  }

  Future<bool> initializeIfNeeded() async {
    final path = await _databasePath();
    final exists = await databaseExists(path);
    final db = await database;
    await _seedSampleDataIfEmpty(db);
    return !exists;
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE polling_station (
        station_id INTEGER PRIMARY KEY,
        station_name TEXT,
        zone TEXT,
        province TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE violation_type (
        type_id INTEGER PRIMARY KEY,
        type_name TEXT,
        severity TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE incident_report (
        report_id INTEGER PRIMARY KEY AUTOINCREMENT,
        station_id INTEGER,
        type_id INTEGER,
        reporter_name TEXT,
        description TEXT,
        evidence_photo TEXT,
        timestamp TEXT,
        ai_result TEXT,
        ai_confidence REAL,
        FOREIGN KEY (station_id) REFERENCES polling_station(station_id),
        FOREIGN KEY (type_id) REFERENCES violation_type(type_id)
      )
    ''');
  }

  Future<void> _seedSampleDataIfEmpty(Database db) async {
    final stationCountRow = await db.rawQuery('SELECT COUNT(*) AS total FROM polling_station');
    final stationCount = (stationCountRow.first['total'] as int?) ?? 0;

    final violationCountRow = await db.rawQuery('SELECT COUNT(*) AS total FROM violation_type');
    final violationCount = (violationCountRow.first['total'] as int?) ?? 0;

    final incidentCountRow = await db.rawQuery('SELECT COUNT(*) AS total FROM incident_report');
    final incidentCount = (incidentCountRow.first['total'] as int?) ?? 0;

    final stations = [
      {'station_id': 101, 'station_name': 'โรงเรียนวัดพระมหาธาตุ', 'zone': 'เขต 1', 'province': 'นครศรีธรรมราช'},
      {'station_id': 102, 'station_name': 'เต็นท์หน้าตลาดท่าวัง', 'zone': 'เขต 1', 'province': 'นครศรีธรรมราช'},
      {'station_id': 103, 'station_name': 'ศาลากลางหมู่บ้านศรีวง', 'zone': 'เขต 2', 'province': 'นครศรีธรรมราช'},
      {'station_id': 104, 'station_name': 'หอประชุมอำเภอทุ่งสง', 'zone': 'เขต 3', 'province': 'นครศรีธรรมราช'},
    ];

    final violations = [
      {'type_id': 1, 'type_name': 'ซื้อสิทธิ์ขายเสียง (Buying Votes)', 'severity': 'High'},
      {'type_id': 2, 'type_name': 'ขนคนไปลงคะแนน (Transportation)', 'severity': 'High'},
      {'type_id': 3, 'type_name': 'หาเสียงเกินเวลา (Overtime Campaign)', 'severity': 'Medium'},
      {'type_id': 4, 'type_name': 'ทำลายป้ายหาเสียง (Vandalism)', 'severity': 'Low'},
      {'type_id': 5, 'type_name': 'เจ้าหน้าที่วางตัวไม่เป็นกลาง (Bias Official)', 'severity': 'High'},
    ];

    final incidents = [
      {
        'station_id': 101,
        'type_id': 1,
        'reporter_name': 'พงษ์เลิศดี',
        'description': 'พบแชร์ธนาคารแลกเงินบริเวณหน้าหน่วย',
        'evidence_photo': null,
        'timestamp': '2026-02-08 09:30:00',
        'ai_result': 'Money',
        'ai_confidence': 0.95,
      },
      {
        'station_id': 102,
        'type_id': 3,
        'reporter_name': 'สมชาย ใจกล้า',
        'description': 'มีการเปิดรถแห่เสียงดังรบกวน',
        'evidence_photo': null,
        'timestamp': '2026-02-08 10:15:00',
        'ai_result': 'Crowd',
        'ai_confidence': 0.75,
      },
      {
        'station_id': 103,
        'type_id': 5,
        'reporter_name': 'Anonymous',
        'description': 'เจ้าหน้าที่พูดคุยชี้นำผู้ลงคะแนน',
        'evidence_photo': null,
        'timestamp': '2026-02-08 11:00:00',
        'ai_result': null,
        'ai_confidence': 0.0,
      },
    ];

    final batch = db.batch();
    if (stationCount == 0) {
      for (final item in stations) {
        batch.insert('polling_station', item);
      }
    }
    if (violationCount == 0) {
      for (final item in violations) {
        batch.insert('violation_type', item);
      }
    }
    if (incidentCount == 0) {
      for (final item in incidents) {
        batch.insert('incident_report', item);
      }
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, Object?>>> getAllStations() async {
    final db = await database;
    return db.query('polling_station', orderBy: 'station_id ASC');
  }

  Future<List<Map<String, Object?>>> getAllViolations() async {
    final db = await database;
    return db.query('violation_type', orderBy: 'type_id ASC');
  }

  Future<int> insertIncident(Map<String, Object?> data) async {
    final db = await database;
    return db.insert('incident_report', data);
  }

  Future<int> countAllIncidents() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS total FROM incident_report');
    return (result.first['total'] as int?) ?? 0;
  }

  Future<List<Map<String, Object?>>> getTop3Stations() async {
    final db = await database;
    return db.rawQuery('''
      SELECT p.station_name, COUNT(i.report_id) AS total
      FROM incident_report i
      JOIN polling_station p ON p.station_id = i.station_id
      GROUP BY i.station_id
      ORDER BY total DESC
      LIMIT 3
    ''');
  }

  Future<bool> isDuplicateStationName(String stationName, int currentStationId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM polling_station WHERE station_name = ? AND station_id != ?',
      [stationName, currentStationId],
    );
    final count = (result.first['total'] as int?) ?? 0;
    return count > 0;
  }

  Future<int> countIncidentsByStation(int stationId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM incident_report WHERE station_id = ?',
      [stationId],
    );
    return (result.first['total'] as int?) ?? 0;
  }

  Future<int> updateStation({
    required int stationId,
    required String stationName,
    required String zone,
    required String province,
  }) async {
    final db = await database;
    return db.update(
      'polling_station',
      {'station_name': stationName, 'zone': zone, 'province': province},
      where: 'station_id = ?',
      whereArgs: [stationId],
    );
  }

  Future<List<Map<String, Object?>>> getIncidentListWithJoins() async {
    final db = await database;
    return db.rawQuery('''
      SELECT i.report_id, i.reporter_name, i.description, i.evidence_photo, i.timestamp,
             p.station_name, v.type_name, v.severity
      FROM incident_report i
      JOIN polling_station p ON p.station_id = i.station_id
      JOIN violation_type v ON v.type_id = i.type_id
      ORDER BY i.report_id DESC
    ''');
  }

  Future<int> deleteIncident(int reportId) async {
    final db = await database;
    return db.delete('incident_report', where: 'report_id = ?', whereArgs: [reportId]);
  }

  Future<List<Map<String, Object?>>> searchIncidents({
    required String keyword,
    required String? severity,
  }) async {
    final db = await database;
    final likeKeyword = '%$keyword%';

    if (severity == null || severity.isEmpty) {
      return db.rawQuery('''
        SELECT i.report_id, i.reporter_name, i.description, i.timestamp,
               p.station_name, v.type_name, v.severity
        FROM incident_report i
        JOIN polling_station p ON p.station_id = i.station_id
        JOIN violation_type v ON v.type_id = i.type_id
        WHERE i.reporter_name LIKE ? OR i.description LIKE ?
        ORDER BY i.report_id DESC
      ''', [likeKeyword, likeKeyword]);
    }

    return db.rawQuery('''
      SELECT i.report_id, i.reporter_name, i.description, i.timestamp,
             p.station_name, v.type_name, v.severity
      FROM incident_report i
      JOIN polling_station p ON p.station_id = i.station_id
      JOIN violation_type v ON v.type_id = i.type_id
      WHERE (i.reporter_name LIKE ? OR i.description LIKE ?)
        AND v.severity = ?
      ORDER BY i.report_id DESC
    ''', [likeKeyword, likeKeyword, severity]);
  }
}

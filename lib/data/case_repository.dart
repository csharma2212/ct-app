import 'dart:convert';
import 'dart:io';

import 'package:ct_app/domain/lirads_models.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class CaseRecord {
  const CaseRecord({
    this.id,
    required this.caseCode,
    required this.input,
    required this.shorthandNote,
    required this.category,
    required this.updatedAtIso,
  });

  final int? id;
  final String caseCode;
  final LiradsInput input;
  final String shorthandNote;
  final String category;
  final String updatedAtIso;
}

class CaseRepository {
  CaseRepository._(this._db);

  final Database _db;

  static Future<CaseRepository> open({String? dbPath}) async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final resolvedPath = dbPath ?? p.join(await getDatabasesPath(), 'ct_app.db');
    final db = await openDatabase(
      resolvedPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cases (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            case_code TEXT NOT NULL UNIQUE,
            segment TEXT NOT NULL,
            size_mm REAL NOT NULL,
            category TEXT NOT NULL,
            shorthand_note TEXT NOT NULL,
            input_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          );
        ''');
        await db.execute('''
          CREATE VIRTUAL TABLE cases_fts USING fts5(
            case_code,
            segment,
            category,
            shorthand_note,
            content='cases',
            content_rowid='id'
          );
        ''');
      },
    );
    return CaseRepository._(db);
  }

  Future<int> saveDraft(CaseRecord record) async {
    final data = {
      'case_code': record.caseCode,
      'segment': record.input.couinaudSegment,
      'size_mm': record.input.sizeMm,
      'category': record.category,
      'shorthand_note': record.shorthandNote,
      'input_json': jsonEncode(record.input.toJson()),
      'updated_at': record.updatedAtIso,
    };

    final existing = await _db.query(
      'cases',
      columns: ['id'],
      where: 'case_code = ?',
      whereArgs: [record.caseCode],
      limit: 1,
    );

    if (existing.isEmpty) {
      final id = await _db.insert('cases', data);
      await _db.insert('cases_fts', {
        'rowid': id,
        'case_code': record.caseCode,
        'segment': record.input.couinaudSegment,
        'category': record.category,
        'shorthand_note': record.shorthandNote,
      });
      return id;
    } else {
      final id = existing.first['id'] as int;
      await _db.update('cases', data, where: 'id = ?', whereArgs: [id]);
      await _db.delete('cases_fts', where: 'rowid = ?', whereArgs: [id]);
      await _db.insert('cases_fts', {
        'rowid': id,
        'case_code': record.caseCode,
        'segment': record.input.couinaudSegment,
        'category': record.category,
        'shorthand_note': record.shorthandNote,
      });
      return id;
    }
  }

  Future<CaseRecord?> loadLatestDraft() async {
    final rows = await _db.query(
      'cases',
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final inputMap = jsonDecode(row['input_json'] as String) as Map<String, dynamic>;
    return CaseRecord(
      id: row['id'] as int?,
      caseCode: row['case_code'] as String,
      input: LiradsInput.fromJson(inputMap),
      shorthandNote: row['shorthand_note'] as String,
      category: row['category'] as String,
      updatedAtIso: row['updated_at'] as String,
    );
  }

  Future<List<Map<String, Object?>>> searchCases(String query) async {
    if (query.trim().isEmpty) {
      return _db.query('cases', orderBy: 'updated_at DESC', limit: 50);
    }
    return _db.rawQuery(
      'SELECT c.* FROM cases c JOIN cases_fts f ON c.id = f.rowid WHERE cases_fts MATCH ? ORDER BY c.updated_at DESC LIMIT 50;',
      [query.trim()],
    );
  }

  Future<void> close() => _db.close();
}

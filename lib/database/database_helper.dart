import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/note_model.dart';

// In-Memory fallback DB mock specifically for Flutter Web testing
class MockWebDatabase {
  final Map<String, NoteModel> notesTable = {};
  final Set<String> pendingDeletesTable = {};
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  
  // Web Fallback Memory Database
  final MockWebDatabase _webDb = MockWebDatabase();

  DatabaseHelper._init();

  Future<Database> get database async {
    if (kIsWeb) {
      throw UnsupportedError("SQLite direct access is not supported on web target.");
    }
    if (_database != null) return _database!;
    _database = await _initDB('notes.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        syncStatus INTEGER NOT NULL,
        lastModified TEXT NOT NULL,
        version INTEGER NOT NULL,
        serverTitle TEXT,
        serverContent TEXT,
        serverVersion INTEGER
      )
    ''');
    
    await db.execute('''
      CREATE TABLE pending_deletes (
        id TEXT PRIMARY KEY,
        deletedAt TEXT NOT NULL
      )
    ''');
  }

  // --- Note Operations ---

  Future<void> insertNote(NoteModel note) async {
    if (kIsWeb) {
      _webDb.notesTable[note.id] = note;
      return;
    }
    final db = await instance.database;
    await db.insert(
      'notes',
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<NoteModel>> getNotes() async {
    if (kIsWeb) {
      final list = _webDb.notesTable.values.toList();
      list.sort((a, b) => b.lastModified.compareTo(a.lastModified));
      return list;
    }
    final db = await instance.database;
    final orderBy = 'lastModified DESC';
    final result = await db.query('notes', orderBy: orderBy);
    return result.map((json) => NoteModel.fromMap(json)).toList();
  }

  Future<NoteModel?> getNoteById(String id) async {
    if (kIsWeb) {
      return _webDb.notesTable[id];
    }
    final db = await instance.database;
    final maps = await db.query(
      'notes',
      columns: null,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return NoteModel.fromMap(maps.first);
    }
    return null;
  }

  Future<void> updateNote(NoteModel note) async {
    if (kIsWeb) {
      _webDb.notesTable[note.id] = note;
      return;
    }
    final db = await instance.database;
    await db.update(
      'notes',
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  Future<void> deleteNote(String id) async {
    if (kIsWeb) {
      final existing = _webDb.notesTable[id];
      if (existing != null) {
        _webDb.pendingDeletesTable.add(id);
      }
      _webDb.notesTable.remove(id);
      return;
    }
    final db = await instance.database;
    
    final existing = await getNoteById(id);
    if (existing != null) {
      await db.insert(
        'pending_deletes',
        {'id': id, 'deletedAt': DateTime.now().toIso8601String()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await db.delete(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteNoteLocallyDirectly(String id) async {
    if (kIsWeb) {
      _webDb.notesTable.remove(id);
      return;
    }
    final db = await instance.database;
    await db.delete(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Pending Deletes Operations ---

  Future<List<String>> getPendingDeletes() async {
    if (kIsWeb) {
      return _webDb.pendingDeletesTable.toList();
    }
    final db = await instance.database;
    final result = await db.query('pending_deletes');
    return result.map((row) => row['id'] as String).toList();
  }

  Future<void> removePendingDelete(String id) async {
    if (kIsWeb) {
      _webDb.pendingDeletesTable.remove(id);
      return;
    }
    final db = await instance.database;
    await db.delete(
      'pending_deletes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAll() async {
    if (kIsWeb) {
      _webDb.notesTable.clear();
      _webDb.pendingDeletesTable.clear();
      return;
    }
    final db = await instance.database;
    await db.delete('notes');
    await db.delete('pending_deletes');
  }

  Future close() async {
    if (kIsWeb) return;
    final db = await instance.database;
    db.close();
  }
}

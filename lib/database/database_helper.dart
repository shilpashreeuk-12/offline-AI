import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/lesson.dart';
import '../models/progress.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('vidyodaya_v4.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE progress ADD COLUMN unique_event_id TEXT');
      await _createNotesAndAssignments(db);
    }
    if (oldVersion < 3) {
      // Ensure quiz_questions exists
      await db.execute('''
        CREATE TABLE IF NOT EXISTS quiz_questions (
          id INTEGER PRIMARY KEY,
          noteId INTEGER,
          question TEXT,
          options TEXT,
          answer TEXT
        )
      ''');
    }
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE lessons (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        keywords TEXT NOT NULL,
        summary TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE progress (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lessonId TEXT NOT NULL,
        isCompleted INTEGER NOT NULL,
        quizScore INTEGER NOT NULL,
        isSynced INTEGER NOT NULL,
        unique_event_id TEXT
      )
    ''');

    await _createNotesAndAssignments(db);
  }

  Future<void> _createNotesAndAssignments(Database db) async {
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY,
        title TEXT,
        url TEXT,
        category TEXT,
        date TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        payload TEXT,
        type TEXT,
        timestamp TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE quiz_questions (
        id INTEGER PRIMARY KEY,
        noteId INTEGER,
        question TEXT,
        options TEXT,
        answer TEXT
      )
    ''');
    
    await db.execute('''
      CREATE TABLE flashcards (
        id INTEGER PRIMARY KEY,
        noteId INTEGER,
        front TEXT,
        back TEXT
      )
    ''');
  }

  Future<void> loadInitialLessons() async {
    final db = await instance.database;
    final countSq = await db.rawQuery('SELECT COUNT(*) FROM lessons');
    int count = Sqflite.firstIntValue(countSq) ?? 0;

    if (count == 0) {
      final String response = await rootBundle.loadString('assets/lessons.json');
      final data = await json.decode(response);
      for (var item in data) {
        await db.insert('lessons', Lesson.fromJson(item).toMap());
      }
    }
  }

  Future<List<Lesson>> getLessons() async {
    final db = await instance.database;
    final result = await db.query('lessons');
    return result.map((json) => Lesson.fromMap(json)).toList();
  }
  
  Future<List<Progress>> getAllProgress() async {
    final db = await instance.database;
    final result = await db.query('progress');
    return result.map((json) => Progress.fromMap(json)).toList();
  }

  Future<Progress?> getProgress(String lessonId) async {
    final db = await instance.database;
    final maps = await db.query(
      'progress',
      where: 'lessonId = ?',
      whereArgs: [lessonId],
    );

    if (maps.isNotEmpty) {
      return Progress.fromMap(maps.first);
    }
    return null;
  }

  Future<void> saveProgress(Progress progress) async {
    final db = await instance.database;
    final existing = await getProgress(progress.lessonId);
    
    if (existing != null) {
      final updateMap = progress.toMap();
      updateMap.remove('id'); 
      await db.update(
        'progress',
        updateMap,
        where: 'lessonId = ?',
        whereArgs: [progress.lessonId],
      );
    } else {
      await db.insert('progress', progress.toMap());
    }
  }

  Future<List<Progress>> getUnsyncedProgress() async {
    final db = await instance.database;
    final result = await db.query(
      'progress',
      where: 'isSynced = ?',
      whereArgs: [0],
    );
    return result.map((json) => Progress.fromMap(json)).toList();
  }

  Future<void> markAsSynced(int? id) async {
    if (id == null) return;
    final db = await instance.database;
    await db.update(
      'progress',
      {'isSynced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> saveQuizQuestion(int noteId, dynamic q) async {
    final db = await instance.database;
    await db.insert('quiz_questions', {
      'id': q['id'],
      'noteId': noteId,
      'question': q['question'],
      'options': jsonEncode(q['options']),
      'answer': q['answer']
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<dynamic>> getLocalQuiz(int noteId) async {
    final db = await instance.database;
    final res = await db.query('quiz_questions', where: 'noteId = ?', whereArgs: [noteId]);
    return res.map((row) => {
      'id': row['id'],
      'question': row['question'],
      'options': jsonDecode(row['options'] as String),
      'answer': row['answer']
    }).toList();
  }

  Future<void> deleteQuizQuestions(int noteId) async {
    final db = await instance.database;
    await db.delete('quiz_questions', where: 'noteId = ?', whereArgs: [noteId]);
  }

  Future<void> saveFlashcard(int noteId, dynamic c) async {
    final db = await instance.database;
    await db.insert('flashcards', {
      'id': c['id'],
      'noteId': noteId,
      'front': c['front'],
      'back': c['back']
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<dynamic>> getLocalFlashcards(int noteId) async {
    final db = await instance.database;
    final res = await db.query('flashcards', where: 'noteId = ?', whereArgs: [noteId]);
    return res;
  }

  Future<void> deleteFlashcards(int noteId) async {
    final db = await instance.database;
    await db.delete('flashcards', where: 'noteId = ?', whereArgs: [noteId]);
  }
}

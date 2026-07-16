import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/recent_file_model.dart';

/// SQLite service — v2 adds processing_history table.
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'csc_toolkit.db');
    return openDatabase(
      path,
      version: 2,
      onCreate: (db, _) async {
        await _createTables(db);
        await _seedData(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS processing_history (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              toolId TEXT NOT NULL,
              toolName TEXT NOT NULL,
              inputFile TEXT,
              outputFile TEXT,
              operation TEXT NOT NULL,
              status TEXT NOT NULL DEFAULT 'completed',
              processingTimeMs INTEGER DEFAULT 0,
              createdAt TEXT NOT NULL
            )
          ''');
        }
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE recent_files (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fileName TEXT NOT NULL,
        toolUsed TEXT NOT NULL,
        date TEXT NOT NULL,
        status TEXT NOT NULL,
        filePath TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE favorites (
        toolId TEXT PRIMARY KEY
      )
    ''');
    await db.execute('''
      CREATE TABLE tool_usage (
        toolId TEXT PRIMARY KEY,
        usageCount INTEGER NOT NULL DEFAULT 0,
        lastUsed TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE processing_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        toolId TEXT NOT NULL,
        toolName TEXT NOT NULL,
        inputFile TEXT,
        outputFile TEXT,
        operation TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'completed',
        processingTimeMs INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _seedData(Database db) async {
    final seeds = [
      {'fileName': 'photo_portrait.jpg',  'toolUsed': 'Background Remove',   'date': '2024-01-15', 'status': 'Completed'},
      {'fileName': 'passport_john.jpg',   'toolUsed': 'Passport Photo',       'date': '2024-01-15', 'status': 'Completed'},
      {'fileName': 'docs_merge.pdf',      'toolUsed': 'PDF Merge',            'date': '2024-01-14', 'status': 'Completed'},
      {'fileName': 'aadhaar_copy.pdf',    'toolUsed': 'Aadhaar Tools',        'date': '2024-01-14', 'status': 'Completed'},
      {'fileName': 'qrcode_shop.png',     'toolUsed': 'QR Generator',         'date': '2024-01-13', 'status': 'Completed'},
      {'fileName': 'invoice_jan.pdf',     'toolUsed': 'PDF Compress',         'date': '2024-01-13', 'status': 'Completed'},
      {'fileName': 'signature_001.png',   'toolUsed': 'Signature Tool',       'date': '2024-01-12', 'status': 'Completed'},
      {'fileName': 'pan_scan.jpg',        'toolUsed': 'PAN Tools',            'date': '2024-01-12', 'status': 'Completed'},
      {'fileName': 'enhanced_photo.jpg',  'toolUsed': 'Advanced Enhance',     'date': '2024-01-11', 'status': 'Completed'},
      {'fileName': 'batch_output.zip',    'toolUsed': 'Batch Processing',     'date': '2024-01-10', 'status': 'Completed'},
    ];
    for (final s in seeds) {
      await db.insert('recent_files', s);
    }
  }

  // ── Recent Files ─────────────────────────────────────────────────────────
  Future<List<RecentFileModel>> getRecentFiles({int limit = 50}) async {
    final d = await db;
    final rows = await d.query('recent_files', orderBy: 'id DESC', limit: limit);
    return rows.map(RecentFileModel.fromMap).toList();
  }

  Future<void> addRecentFile(RecentFileModel file) async {
    final d = await db;
    await d.insert('recent_files', file.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearRecentFiles() async {
    final d = await db;
    await d.delete('recent_files');
  }

  // ── Favorites ────────────────────────────────────────────────────────────
  Future<List<String>> getFavoriteIds() async {
    final d = await db;
    final rows = await d.query('favorites');
    return rows.map((r) => r['toolId'] as String).toList();
  }

  Future<void> addFavorite(String toolId) async {
    final d = await db;
    await d.insert('favorites', {'toolId': toolId},
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> removeFavorite(String toolId) async {
    final d = await db;
    await d.delete('favorites', where: 'toolId = ?', whereArgs: [toolId]);
  }

  // ── Tool Usage ───────────────────────────────────────────────────────────
  Future<void> incrementUsage(String toolId) async {
    final d = await db;
    final now = DateTime.now().toIso8601String();
    await d.rawInsert(
      '''INSERT INTO tool_usage (toolId, usageCount, lastUsed)
         VALUES (?, 1, ?)
         ON CONFLICT(toolId) DO UPDATE SET
           usageCount = usageCount + 1,
           lastUsed = ?''',
      [toolId, now, now],
    );
  }

  Future<Map<String, int>> getToolUsage() async {
    final d = await db;
    final rows = await d.query('tool_usage', orderBy: 'usageCount DESC');
    return {for (final r in rows) r['toolId'] as String: r['usageCount'] as int};
  }

  // ── Processing History ───────────────────────────────────────────────────
  Future<void> addProcessingHistory({
    required String toolId,
    required String toolName,
    required String operation,
    String? inputFile,
    String? outputFile,
    String status = 'completed',
    int processingTimeMs = 0,
  }) async {
    final d = await db;
    await d.insert('processing_history', {
      'toolId': toolId,
      'toolName': toolName,
      'operation': operation,
      'inputFile': inputFile,
      'outputFile': outputFile,
      'status': status,
      'processingTimeMs': processingTimeMs,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getProcessingHistory({int limit = 100}) async {
    final d = await db;
    return d.query('processing_history', orderBy: 'id DESC', limit: limit);
  }

  Future<void> clearProcessingHistory() async {
    final d = await db;
    await d.delete('processing_history');
  }
}


import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/puzzle.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('trick_solver_levels.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 5,
        onCreate: _createDB,
        onUpgrade: _upgradeDB,
      ),
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
CREATE TABLE custom_puzzles (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  northHand TEXT NOT NULL,
  eastHand TEXT NOT NULL,
  southHand TEXT NOT NULL,
  westHand TEXT NOT NULL,
  leader TEXT NOT NULL,
  targetTricks INTEGER NOT NULL,
  level INTEGER NOT NULL,
  puzzleNumber INTEGER NOT NULL,
  hint TEXT,
  isTrumpGame INTEGER NOT NULL DEFAULT 0,
  trumpSuit INTEGER NOT NULL DEFAULT 4,
  forcedLeadCard TEXT,
  solutions TEXT,
  howToPlayNFlex TEXT,
  howToPlaySFlex TEXT
)
''');
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE custom_puzzles ADD COLUMN forcedLeadCard TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE custom_puzzles ADD COLUMN isTrumpGame INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 5) {
      // Drop and recreate to add solutions/howToPlay/trumpSuit columns.
      // PuzzleImporter will re-import from the JSON bundle on next launch.
      await db.execute('DROP TABLE IF EXISTS custom_puzzles');
      await _createDB(db, newVersion);
    }
  }

  Future<void> insertPuzzle(Puzzle puzzle) async {
    final db = await instance.database;
    await db.insert('custom_puzzles', puzzle.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> insertPuzzles(List<Puzzle> puzzles) async {
    final db = await instance.database;
    final batch = db.batch();
    for (final p in puzzles) {
      batch.insert('custom_puzzles', p.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<int> getPuzzleCount() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) FROM custom_puzzles');
    if (result.isNotEmpty) {
      return result.first.values.first as int? ?? 0;
    }
    return 0;
  }

  Future<List<Puzzle>> getAllPuzzles() async {
    final db = await instance.database;
    final result = await db.query('custom_puzzles', orderBy: 'level ASC, puzzleNumber ASC');
    return result.map((map) => Puzzle.fromMap(map)).toList();
  }


  Future<int> deletePuzzle(String id) async {
    final db = await instance.database;
    return await db.delete('custom_puzzles', where: 'id = ?', whereArgs: [id]);
  }

  /// Replace ALL fields of an existing puzzle (identified by [puzzle.id]).
  Future<int> updatePuzzle(Puzzle puzzle) async {
    final db = await instance.database;
    return await db.update(
      'custom_puzzles',
      puzzle.toMap(),
      where: 'id = ?',
      whereArgs: [puzzle.id],
    );
  }

  Future<int> renamePuzzle(String id, String newTitle) async {
    final db = await instance.database;
    return await db.update(
      'custom_puzzles',
      {'title': newTitle},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}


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
        version: 1,
        onCreate: _createDB,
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
  hint TEXT
)
''');
  }

  Future<void> insertPuzzle(Puzzle puzzle) async {
    final db = await instance.database;
    await db.insert('custom_puzzles', puzzle.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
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
}

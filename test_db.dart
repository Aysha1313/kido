import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
void main() async {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final dbPath = 'trick_solver_levels.db';
  print(await databaseFactory.getDatabasesPath());
  final db = await databaseFactory.openDatabase(dbPath);
  final count = await db.rawQuery('SELECT COUNT(*) FROM custom_puzzles');
  print('Count: $count');
}

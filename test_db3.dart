import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() async {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final dbPath = 'd:/gaming/trick_solver/.dart_tool/sqflite_common_ffi/databases/trick_solver_levels.db';
  final db = await databaseFactory.openDatabase(dbPath);
  final countResult = await db.rawQuery('SELECT COUNT(*) FROM custom_puzzles');
  print('DB Count: \');
}

import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/puzzle.dart';
import 'database_helper.dart';

class PuzzleImporter {
  static Future<void> importPuzzlesIfEmpty() async {
    final count = await DatabaseHelper.instance.getPuzzleCount();
    // Reimport if the DB doesn't have the full set yet.
    // The count is 0 after a DB schema upgrade (table is dropped and recreated).
    if (count >= 400) {
      // Already have a full dataset — but check if solutions column is populated.
      // If the first puzzle has no solutions data, we need to reimport.
      final db = await DatabaseHelper.instance.database;
      final sample = await db.rawQuery(
          'SELECT solutions FROM custom_puzzles WHERE solutions IS NOT NULL AND solutions != \'[]\' LIMIT 1');
      final sampleTrump = await db.rawQuery(
          'SELECT trumpSuit FROM custom_puzzles WHERE isTrumpGame = 1 AND trumpSuit != 4 LIMIT 1');
      if (sample.isNotEmpty && sampleTrump.isNotEmpty) return; // Already has solutions and trump data.
      // Wipe and reimport to populate the solutions column.
      await db.execute('DELETE FROM custom_puzzles');
    }

    try {
      final jsonString = await rootBundle.loadString('assets/levels.json');
      final List<dynamic> jsonList = jsonDecode(jsonString);
      
      final List<Puzzle> puzzlesToInsert = [];

      for (final levelGroup in jsonList) {
        if (levelGroup is List) {
          for (final puzzleJson in levelGroup) {
            try {
              final puzzle = Puzzle.fromRawJson(puzzleJson as Map<String, dynamic>);
              puzzlesToInsert.add(puzzle);
            } catch (e) {
              print('Error parsing puzzle: $e');
            }
          }
        }
      }

      if (puzzlesToInsert.isNotEmpty) {
        final db = await DatabaseHelper.instance.database;
        await db.execute('DELETE FROM custom_puzzles'); // Clear mock or partial data
        await DatabaseHelper.instance.insertPuzzles(puzzlesToInsert);
        print('Successfully imported ${puzzlesToInsert.length} puzzles.');
      }
    } catch (e) {
      print('Error loading puzzles from assets: $e');
    }
  }
}

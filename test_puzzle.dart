import 'dart:convert';
import 'dart:io';
import 'lib/models/puzzle.dart';
import 'lib/database/predefined_trump_suits.dart';

void main() {
  final file = File('assets/levels.json');
  final data = jsonDecode(file.readAsStringSync());
  for (final group in data) {
    if (group is List) {
      for (final p in group) {
        if (p['Id'] == 19) {
          final puzzle = Puzzle.fromRawJson(p);
          print('trumpSuit from JSON: ${puzzle.trumpSuit}');
          print('predefined: ${predefinedTrumpSuits[19]}');
        }
      }
    }
  }
}

import 'dart:convert';
import 'dart:io';

class Puzzle {
  static void _parseRawCard(String s) {
    final parts = s.replaceAll('\"', '').split('_');
    final suit = parts[0];
    int rank;
    switch (parts[1]) {
      case 'A': rank = 14; break;
      case 'K': rank = 13; break;
      case 'Q': rank = 12; break;
      case 'J': rank = 11; break;
      default: rank = int.parse(parts[1]);
    }
  }

  static void fromRawJson(Map<String, dynamic> json) {
    final cards = json['Cards'] as List;
    (cards[0] as List).forEach((c) => _parseRawCard(c.toString()));
    (cards[1] as List).forEach((c) => _parseRawCard(c.toString()));
    (cards[2] as List).forEach((c) => _parseRawCard(c.toString()));
    (cards[3] as List).forEach((c) => _parseRawCard(c.toString()));
    
    final level = json['Level'] as int;
    final puzzleNumber = json['GameNumber'] as int;
    final targetTricks = json['TricksToWin'] as int;
  }
}

void main() {
  final jsonString = File('assets/levels.json').readAsStringSync();
  final List<dynamic> jsonList = jsonDecode(jsonString);
  int success = 0;
  int errCount = 0;
  for (final levelGroup in jsonList) {
    if (levelGroup is List) {
      for (final puzzleJson in levelGroup) {
        if (puzzleJson['Level'] == 1) {
          try {
            Puzzle.fromRawJson(puzzleJson as Map<String, dynamic>);
            success++;
          } catch(e) {
            errCount++;
          }
        }
      }
    }
  }
  File('parse_result.txt').writeAsStringSync('Success: \, Err: \');
}

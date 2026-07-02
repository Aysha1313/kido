import 'dart:convert';
import 'dart:io';

class CardModel {
  final String suit;
  final int rank;
  CardModel(this.suit, this.rank);
  @override
  String toString() => '\\';
}

class Puzzle {
  static CardModel? _parseCard(String? s) {
    if (s == null || s.isEmpty || s == '_' || s == '\"_\"') return null;
    if (s.contains('_')) return _parseRawCard(s); 
    final suit = s[s.length - 1];
    final rank = int.tryParse(s.substring(0, s.length - 1));
    if (rank == null) return null;
    return CardModel(suit, rank);
  }

  static CardModel _parseRawCard(String s) {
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
    return CardModel(suit, rank);
  }

  static void fromRawJson(Map<String, dynamic> json) {
    final cards = json['Cards'] as List;
    final southHand = (cards[0] as List).map((c) => _parseRawCard(c.toString())).toList();
    final westHand = (cards[1] as List).map((c) => _parseRawCard(c.toString())).toList();
    final northHand = (cards[2] as List).map((c) => _parseRawCard(c.toString())).toList();
    final eastHand = (cards[3] as List).map((c) => _parseRawCard(c.toString())).toList();
    _parseCard(json['StartingCard']?.toString());
    
    final level = json['Level'] as int;
    final puzzleNumber = json['GameNumber'] as int;
    final hint = json['Hint']?.toString();
    final isTrumpGame = json['IsTrumpGame'] as bool? ?? false;
    final targetTricks = json['TricksToWin'] as int;
  }
}

void main() {
  final jsonString = File('assets/levels.json').readAsStringSync();
  final List<dynamic> jsonList = jsonDecode(jsonString);
  int success = 0;
  int error = 0;
  var log = '';
  for (final levelGroup in jsonList) {
    if (levelGroup is List) {
      for (final puzzleJson in levelGroup) {
        try {
          Puzzle.fromRawJson(puzzleJson as Map<String, dynamic>);
          success++;
        } catch (e, st) {
          if (error < 5) { log += 'Error \: \\n\\n'; }
          error++;
        }
      }
    }
  }
  log += 'Success: \, Errors: \\n';
  File('parse_log.txt').writeAsStringSync(log);
}

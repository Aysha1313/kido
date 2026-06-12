import 'dart:convert';
import 'card.dart';

/// Represents a complete puzzle configuration
class Puzzle {
  final String id;
  final String title;
  final String description;
  final List<CardModel> northHand;
  final List<CardModel> eastHand;
  final List<CardModel> southHand;
  final List<CardModel> westHand;
  final String leader;
  final int targetTricks; // NS must win at least this many
  final int level;
  final int puzzleNumber;
  final String? hint;

  const Puzzle({
    required this.id,
    required this.title,
    required this.description,
    required this.northHand,
    required this.eastHand,
    required this.southHand,
    required this.westHand,
    required this.leader,
    required this.targetTricks,
    this.level = 0,
    this.puzzleNumber = 0,
    this.hint,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'northHand': northHand.map((c) => c.toJson()).toList(),
        'eastHand': eastHand.map((c) => c.toJson()).toList(),
        'southHand': southHand.map((c) => c.toJson()).toList(),
        'westHand': westHand.map((c) => c.toJson()).toList(),
        'leader': leader,
        'targetTricks': targetTricks,
        'level': level,
        'puzzleNumber': puzzleNumber,
        'hint': hint,
      };

  factory Puzzle.fromJson(Map<String, dynamic> json) => Puzzle(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        northHand: (json['northHand'] as List)
            .map((c) => CardModel.fromJson(c as Map<String, dynamic>))
            .toList(),
        eastHand: (json['eastHand'] as List)
            .map((c) => CardModel.fromJson(c as Map<String, dynamic>))
            .toList(),
        southHand: (json['southHand'] as List)
            .map((c) => CardModel.fromJson(c as Map<String, dynamic>))
            .toList(),
        westHand: (json['westHand'] as List)
            .map((c) => CardModel.fromJson(c as Map<String, dynamic>))
            .toList(),
        leader: json['leader'] as String,
        targetTricks: json['targetTricks'] as int,
        level: json['level'] as int? ?? 0,
        puzzleNumber: json['puzzleNumber'] as int? ?? 0,
        hint: json['hint'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'description': description,
        'northHand': jsonEncode(northHand.map((c) => c.toJson()).toList()),
        'eastHand': jsonEncode(eastHand.map((c) => c.toJson()).toList()),
        'southHand': jsonEncode(southHand.map((c) => c.toJson()).toList()),
        'westHand': jsonEncode(westHand.map((c) => c.toJson()).toList()),
        'leader': leader,
        'targetTricks': targetTricks,
        'level': level,
        'puzzleNumber': puzzleNumber,
        'hint': hint,
      };

  factory Puzzle.fromMap(Map<String, dynamic> map) => Puzzle(
        id: map['id'] as String,
        title: map['title'] as String,
        description: map['description'] as String,
        northHand: (jsonDecode(map['northHand'] as String) as List)
            .map((c) => CardModel.fromJson(c as Map<String, dynamic>))
            .toList(),
        eastHand: (jsonDecode(map['eastHand'] as String) as List)
            .map((c) => CardModel.fromJson(c as Map<String, dynamic>))
            .toList(),
        southHand: (jsonDecode(map['southHand'] as String) as List)
            .map((c) => CardModel.fromJson(c as Map<String, dynamic>))
            .toList(),
        westHand: (jsonDecode(map['westHand'] as String) as List)
            .map((c) => CardModel.fromJson(c as Map<String, dynamic>))
            .toList(),
        leader: map['leader'] as String,
        targetTricks: map['targetTricks'] as int,
        level: map['level'] as int,
        puzzleNumber: map['puzzleNumber'] as int,
        hint: map['hint'] as String?,
      );

  int get totalCards => northHand.length; // cards per hand

  int get totalTricks => northHand.length; // max tricks possible
}

/// A library of built-in puzzles
class PuzzleLibrary {
  static List<Puzzle> get all => [
        _puzzle1(),
        _puzzle2(),
        _puzzle3(),
        _puzzle4(),
        _puzzle5(),
        _puzzle6(),
      ];

  // ── 1-card puzzles ────────────────────────────────────────────────────────

  static Puzzle _puzzle1() => Puzzle(
        id: 'p1',
        title: 'Beginner: One Card',
        description: 'North leads. NS must win 1 trick.',
        northHand: [CardModel('S', 14)], // A♠
        eastHand: [CardModel('S', 2)],
        southHand: [CardModel('H', 14)], // A♥
        westHand: [CardModel('H', 2)],
        leader: 'N',
        targetTricks: 1,
        hint: 'North has the highest Spade.',
      );

  // ── 2-card puzzles ────────────────────────────────────────────────────────

  static Puzzle _puzzle2() => Puzzle(
        id: 'p2',
        title: 'Easy: Two Cards',
        description: 'South leads. NS must win 2 tricks.',
        northHand: [CardModel('S', 14), CardModel('H', 14)],
        eastHand: [CardModel('S', 2), CardModel('H', 2)],
        southHand: [CardModel('D', 14), CardModel('C', 14)],
        westHand: [CardModel('D', 2), CardModel('C', 2)],
        leader: 'S',
        targetTricks: 2,
        hint: 'NS hold all four Aces.',
      );

  static Puzzle _puzzle3() => Puzzle(
        id: 'p3',
        title: 'Medium: Suit Reading',
        description: 'North leads. NS must win at least 1 trick.',
        northHand: [CardModel('S', 7), CardModel('H', 13)],
        eastHand: [CardModel('S', 9), CardModel('H', 2)],
        southHand: [CardModel('S', 14), CardModel('H', 3)],
        westHand: [CardModel('S', 3), CardModel('H', 11)],
        leader: 'N',
        targetTricks: 1,
        hint: 'Think about what suit to lead.',
      );

  // ── 4-card puzzles ────────────────────────────────────────────────────────

  static Puzzle _puzzle4() => Puzzle(
        id: 'p4',
        title: 'Hard: Four Cards — Squeeze Play',
        description: 'West leads. Can NS win 2 tricks?',
        northHand: [
          CardModel('S', 14),
          CardModel('H', 14),
          CardModel('D', 5),
          CardModel('C', 5),
        ],
        eastHand: [
          CardModel('S', 13),
          CardModel('H', 13),
          CardModel('D', 4),
          CardModel('C', 4),
        ],
        southHand: [
          CardModel('S', 2),
          CardModel('H', 2),
          CardModel('D', 14),
          CardModel('C', 14),
        ],
        westHand: [
          CardModel('S', 3),
          CardModel('H', 3),
          CardModel('D', 13),
          CardModel('C', 13),
        ],
        leader: 'W',
        targetTricks: 2,
        hint: 'NS hold four Aces distributed across partnerships.',
      );

  static Puzzle _puzzle5() => Puzzle(
        id: 'p5',
        title: 'Expert: Endplay',
        description: 'North leads. NS must win 3 tricks out of 4.',
        northHand: [
          CardModel('S', 14),
          CardModel('S', 13),
          CardModel('H', 14),
          CardModel('D', 2),
        ],
        eastHand: [
          CardModel('S', 12),
          CardModel('S', 11),
          CardModel('H', 13),
          CardModel('D', 3),
        ],
        southHand: [
          CardModel('S', 10),
          CardModel('H', 12),
          CardModel('H', 11),
          CardModel('D', 4),
        ],
        westHand: [
          CardModel('S', 9),
          CardModel('H', 10),
          CardModel('H', 9),
          CardModel('D', 5),
        ],
        leader: 'N',
        targetTricks: 3,
        hint: 'Lead your long suit to establish tricks.',
      );

  static Puzzle _puzzle6() => Puzzle(
        id: 'p6',
        title: 'Master: Communication Play',
        description: 'East leads. Can EW prevent NS from winning 2 tricks?',
        northHand: [
          CardModel('S', 14),
          CardModel('H', 5),
          CardModel('D', 8),
          CardModel('C', 3),
        ],
        eastHand: [
          CardModel('S', 7),
          CardModel('H', 14),
          CardModel('D', 9),
          CardModel('C', 4),
        ],
        southHand: [
          CardModel('S', 13),
          CardModel('H', 6),
          CardModel('D', 7),
          CardModel('C', 2),
        ],
        westHand: [
          CardModel('S', 8),
          CardModel('H', 13),
          CardModel('D', 6),
          CardModel('C', 5),
        ],
        leader: 'E',
        targetTricks: 2,
        hint: 'EW have strong hearts — can NS cope?',
      );
}

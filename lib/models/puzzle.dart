import 'dart:convert';
import 'card.dart';
import '../database/predefined_trump_suits.dart';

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
  final int targetTricks; // NS must win EXACTLY this many (double-dummy optimal)
  final int level;
  final int puzzleNumber;
  final String? hint;
  final bool isTrumpGame;
  /// The specific trump suit (0=Spades, 1=Hearts, 2=Diamonds, 3=Clubs, 4=NoTrump).
  /// Required by DDS solver to evaluate trick outcomes correctly. Defaults to 4 (NT).
  final int trumpSuit;
  /// If set, the very first card played MUST be this card (forced opening lead).
  final CardModel? forcedLead;

  // ── Built-in solution data (from JSON) ──────────────────────────────────────
  //
  // solutions[sol_idx][hand_idx(S=0,W=1,N=2,E=3)][trick_idx] = CardModel
  //
  // Populated from the JSON "Solutions" field for built-in puzzles.
  // Empty for custom puzzles — those use DDS analysis instead.
  final List<List<List<CardModel>>> solutions;

  // Per-trick HowToPlay flexibility for NS players.
  // howToPlayNFlex[trick_idx] = true if North can play ANY card that trick.
  // howToPlaySFlex[trick_idx] = true if South can play ANY card that trick.
  //
  // Parsed from the JSON "HowToPlay" field (value == 'X' means flexible).
  // HowToPlay player order: N=slot0, E=slot1, S=slot2, W=slot3.
  final List<bool> howToPlayNFlex;
  final List<bool> howToPlaySFlex;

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
    this.isTrumpGame = false,
    this.trumpSuit = 4, // 4 = NT
    this.forcedLead,
    this.solutions = const [],
    this.howToPlayNFlex = const [],
    this.howToPlaySFlex = const [],
  });

  // ── Built-in solution helpers ───────────────────────────────────────────────

  /// True if this puzzle has pre-validated solution data from the JSON.
  /// Custom puzzles created via the admin builder will have no solutions.
  bool get hasBuiltInSolutions => solutions.isNotEmpty;

  /// Returns true if NS player [player] ('N' or 'S') playing [card] in
  /// trick number [trickIdx] (0-based) is considered optimal, using the
  /// JSON Solutions + HowToPlay data.
  ///
  /// Logic:
  ///   1. If HowToPlay marks this move as flexible (value == 'X'), always OK.
  ///   2. Otherwise, card must appear in at least one solution variant.
  bool isNSMoveOptimal(String player, int trickIdx, CardModel card) {
    // HowToPlay slot: N=0, E=1, S=2, W=3
    // Solutions hand: S=0, W=1, N=2, E=3
    final isNorth = player == 'N';

    // 1. HowToPlay flexibility check.
    final flex = isNorth
        ? (trickIdx < howToPlayNFlex.length && howToPlayNFlex[trickIdx])
        : (trickIdx < howToPlaySFlex.length && howToPlaySFlex[trickIdx]);
    
    print('[SmartPlay] Checking $player for trick $trickIdx with card $card. Flex: $flex');

    if (flex) return true;

    // 2. Solutions match check (any solution variant).
    final solHand = isNorth ? 2 : 0; // N=2, S=0 in solutions array
    for (int i = 0; i < solutions.length; i++) {
      final sol = solutions[i];
      if (solHand >= sol.length) continue;
      final handPlays = sol[solHand];
      if (trickIdx >= handPlays.length) continue;
      print('[SmartPlay] Solution $i hand $solHand trick $trickIdx has: ${handPlays[trickIdx]}');
      if (handPlays[trickIdx] == card) return true;
    }

    print('[SmartPlay] Move $card was not found in solutions and not flexible. FAILED.');
    return false;
  }

  // ── Serialisation ──────────────────────────────────────────────────────────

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
        'isTrumpGame': isTrumpGame,
        'forcedLead': forcedLead != null
            ? '${forcedLead!.rank}${forcedLead!.suit}'
            : null,
      };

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
        'isTrumpGame': isTrumpGame ? 1 : 0,
        'trumpSuit': trumpSuit,
        'forcedLeadCard': forcedLead != null
            ? '${forcedLead!.suit}_${_rankToStr(forcedLead!.rank)}'
            : null,
        // Serialise solutions as JSON: list[sol][hand][trick] -> "SUIT_RANK"
        'solutions': _encodeSolutions(solutions),
        // Serialise HowToPlay flexibility as two JSON bool arrays.
        'howToPlayNFlex': jsonEncode(howToPlayNFlex),
        'howToPlaySFlex': jsonEncode(howToPlaySFlex),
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
        isTrumpGame: (map['isTrumpGame'] as int? ?? 0) == 1,
        trumpSuit: map['trumpSuit'] as int? ?? 4,
        forcedLead: _parseCard(map['forcedLeadCard'] as String?),
        solutions: _decodeSolutions(map['solutions'] as String?),
        howToPlayNFlex: _decodeBoolList(map['howToPlayNFlex'] as String?),
        howToPlaySFlex: _decodeBoolList(map['howToPlaySFlex'] as String?),
      );

  // ── Encoding helpers ───────────────────────────────────────────────────────

  /// Encode solutions as a JSON string: [[[cardStr, ...], ...], ...]
  static String _encodeSolutions(List<List<List<CardModel>>> sols) {
    final encoded = sols
        .map((sol) => sol
            .map((hand) => hand
                .map((card) => '${card.suit}_${_rankToStr(card.rank)}')
                .toList())
            .toList())
        .toList();
    return jsonEncode(encoded);
  }

  static List<List<List<CardModel>>> _decodeSolutions(String? s) {
    if (s == null || s.isEmpty || s == 'null' || s == '[]') return const [];
    try {
      final raw = jsonDecode(s) as List;
      return raw.map((sol) {
        final solList = sol as List;
        return solList.map((hand) {
          final handList = hand as List;
          return handList
              .where((c) => c != null) // skip null entries
              .map((c) => _parseRawCardOrNull(c.toString()))
              .whereType<CardModel>() // skip unparseable/HTML-tainted cards
              .toList();
        }).toList();
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static List<bool> _decodeBoolList(String? s) {
    if (s == null || s.isEmpty || s == 'null' || s == '[]') return const [];
    try {
      final raw = jsonDecode(s) as List;
      return raw.map((v) => v as bool).toList();
    } catch (_) {
      return const [];
    }
  }

  static String _rankToStr(int rank) {
    switch (rank) {
      case 14: return 'A';
      case 13: return 'K';
      case 12: return 'Q';
      case 11: return 'J';
      default: return rank.toString();
    }
  }

  // ── Raw JSON import (from assets/levels.json) ──────────────────────────────

  /// Parse a card encoded as "rankSuit", e.g. "14S" = Ace of Spades.
  static CardModel? _parseCard(String? s) {
    if (s == null || s.isEmpty || s == '_' || s == '"_"') return null;
    if (s.contains('_')) return _parseRawCard(s); // Support H_3 format

    final suit = s[s.length - 1];
    final rank = int.tryParse(s.substring(0, s.length - 1));
    if (rank == null) return null;
    return CardModel(suit, rank);
  }

  /// Parse raw JSON card format e.g. "H_3", "S_A"
  /// Parse raw JSON card format e.g. "H_3", "S_A"
  /// Returns null for invalid/corrupt card strings.
  static CardModel? _parseRawCardOrNull(String s) {
    try {
      // Strip HTML tags (e.g. "H_J<BR>" → "H_J")
      final clean = s.replaceAll(RegExp(r'<[^>]*>'), '').trim();
      if (!clean.contains('_')) return null;
      final parts = clean.replaceAll('"', '').split('_');
      if (parts.length < 2 || parts[0].isEmpty || parts[1].isEmpty) return null;
      final suit = parts[0];
      int rank;
      switch (parts[1]) {
        case 'A': rank = 14; break;
        case 'K': rank = 13; break;
        case 'Q': rank = 12; break;
        case 'J': rank = 11; break;
        default:
          rank = int.tryParse(parts[1]) ?? -1;
          if (rank < 2 || rank > 14) return null;
      }
      return CardModel(suit, rank);
    } catch (_) {
      return null;
    }
  }

  static CardModel _parseRawCard(String s) {
    // Strip HTML tags (e.g. "H_J<BR>" → "H_J")
    final clean = s.replaceAll(RegExp(r'<[^>]*>'), '').trim();
    final parts = clean.replaceAll('"', '').split('_');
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

  factory Puzzle.fromRawJson(Map<String, dynamic> json) {
    final cards = json['Cards'] as List;
    // Indices: 0 = South, 1 = West, 2 = North, 3 = East
    final southHand = (cards[0] as List).map((c) => _parseRawCard(c.toString())).toList();
    final westHand  = (cards[1] as List).map((c) => _parseRawCard(c.toString())).toList();
    final northHand = (cards[2] as List).map((c) => _parseRawCard(c.toString())).toList();
    final eastHand  = (cards[3] as List).map((c) => _parseRawCard(c.toString())).toList();

    // ── Parse Solutions ──────────────────────────────────────────────────────
    // JSON: Solutions[sol_idx][hand_idx(S=0,W=1,N=2,E=3)][trick_idx] = "H_2"
    final rawSols = json['Solutions'] as List? ?? [];
    final solutions = <List<List<CardModel>>>[];
    for (final rawSol in rawSols) {
      if (rawSol is! List || rawSol.length < 4) continue;
      final sol = <List<CardModel>>[];
      bool validSol = true;
      for (int h = 0; h < 4; h++) {
        final handCards = (rawSol[h] as List)
            .where((c) => c != null)
            .map((c) => _parseRawCardOrNull(c.toString()))
            .whereType<CardModel>()
            .toList();
        sol.add(handCards);
      }
      // Only include solutions where all 4 hands have at least one card.
      if (validSol && sol.every((h) => h.isNotEmpty)) solutions.add(sol);
    }

    // ── Parse HowToPlay flexibility ──────────────────────────────────────────
    // JSON: HowToPlay (string) = [[{suite,value}, {suite,value}, {suite,value}, {suite,value}, trickNum, trickNum], ...]
    // Player order in HowToPlay: N=slot0, E=slot1, S=slot2, W=slot3
    final howToPlayNFlex = <bool>[];
    final howToPlaySFlex = <bool>[];

    final rawHwp = json['HowToPlay'];
    if (rawHwp != null) {
      try {
        final hwpStr = rawHwp is String ? rawHwp : rawHwp.toString();
        final hwpList = jsonDecode(hwpStr) as List;
        for (final trick in hwpList) {
          if (trick is! List) { howToPlayNFlex.add(true); howToPlaySFlex.add(true); continue; }
          // Extract the 4 player dicts
          final playerSlots = trick.whereType<Map>().toList();
          // N = slot 0, S = slot 2
          final nVal   = playerSlots.length > 0 ? (playerSlots[0]['value'] ?? 'X').toString() : 'X';
          final sVal   = playerSlots.length > 2 ? (playerSlots[2]['value'] ?? 'X').toString() : 'X';
          // Flexible if value is 'X' (any card works) or suite is 'X' (any suit).
          // Strip HTML from suite values before checking (e.g. "D*<br>" -> "D*").
          final nSuite = (playerSlots.length > 0
              ? (playerSlots[0]['suite'] ?? 'X').toString()
              : 'X').replaceAll(RegExp(r'<[^>]*>'), '').trim();
          final sSuite = (playerSlots.length > 2
              ? (playerSlots[2]['suite'] ?? 'X').toString()
              : 'X').replaceAll(RegExp(r'<[^>]*>'), '').trim();
          howToPlayNFlex.add(nVal == 'X' || nSuite == 'X');
          howToPlaySFlex.add(sVal == 'X' || sSuite == 'X');
        }
      } catch (_) {
        // If HowToPlay parsing fails, mark all tricks as flexible (safe default).
        final numTricks = northHand.length;
        for (int i = howToPlayNFlex.length; i < numTricks; i++) {
          howToPlayNFlex.add(true);
          howToPlaySFlex.add(true);
        }
      }
    }

    return Puzzle(
      id: json['Id'].toString(),
      title: 'Level ${json['Level']} - Puzzle ${json['GameNumber']}',
      description: '${json['StartingSide']} leads. Target: ${json['TricksToWin']} trick${json['TricksToWin'] == 1 ? '' : 's'}.',
      northHand: northHand,
      eastHand: eastHand,
      southHand: southHand,
      westHand: westHand,
      leader: json['StartingSide'].toString(),
      targetTricks: json['TricksToWin'] as int,
      level: json['Level'] as int,
      puzzleNumber: json['GameNumber'] as int,
      hint: json['Hint']?.toString(),
      isTrumpGame: json['IsTrumpGame'] as bool? ?? false,
      trumpSuit: (json['IsTrumpGame'] == true) 
          ? predefinedTrumpSuits[json['Id'] as int] ?? 4 
          : 4,
      forcedLead: _parseCard(json['StartingCard']?.toString()),
      solutions: solutions,
      howToPlayNFlex: howToPlayNFlex,
      howToPlaySFlex: howToPlaySFlex,
    );
  }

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

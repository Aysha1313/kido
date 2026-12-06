import 'card.dart';
import 'trick.dart';
import 'move.dart';

/// Clockwise player order
const List<String> playerOrder = ['N', 'E', 'S', 'W'];

/// NS partnership
const Set<String> nsPlayers = {'N', 'S'};

/// EW partnership
const Set<String> ewPlayers = {'E', 'W'};

/// Immutable game state used by the solver.
class GameState {
  final Map<String, List<CardModel>> hands; // keyed by 'N','E','S','W'
  final String leader; // who leads the current trick
  final Trick currentTrick;
  final int nsTricks;
  final int ewTricks;
  final int trumpSuit; // 0=S, 1=H, 2=D, 3=C, 4=NT

  const GameState({
    required this.hands,
    required this.leader,
    required this.currentTrick,
    required this.nsTricks,
    required this.ewTricks,
    this.trumpSuit = 4,
  });

  // ── Derived helpers ───────────────────────────────────────────────────────

  /// Total tricks played so far (completed)
  int get totalTricksPlayed => nsTricks + ewTricks;

  /// How many cards each player started with (inferred from current state)
  int get handSize {
    int max = 0;
    for (final h in hands.values) {
      if (h.length > max) max = h.length;
    }
    return max;
  }

  /// True if the game is over (all hands empty and current trick empty)
  bool get isTerminal {
    final allEmpty = hands.values.every((h) => h.isEmpty);
    return allEmpty && currentTrick.plays.isEmpty;
  }

  /// The player who should play next in the current trick.
  /// If trick is empty → it's the leader.
  /// Otherwise → next clockwise from last player who played.
  String get currentPlayer {
    if (currentTrick.plays.isEmpty) return leader;
    final lastPlayer = currentTrick.plays.last.player;
    final idx = playerOrder.indexOf(lastPlayer);
    return playerOrder[(idx + 1) % 4];
  }

  /// Is it NS's turn? (NS maximizes)
  bool get isNSTurn => nsPlayers.contains(currentPlayer);

  // ── State transition ──────────────────────────────────────────────────────

  /// Apply a move and return a new GameState.
  GameState applyMove(Move move) {
    // 1. Remove card from hand
    final newHands = {
      for (final entry in hands.entries)
        entry.key: List<CardModel>.from(entry.value),
    };
    newHands[move.player]!.remove(move.card);

    // 2. Add play to trick
    final newTrick = currentTrick.withPlay(move);

    // 3. If trick is complete, resolve it
    if (newTrick.isComplete) {
      final winner = newTrick.winner(trumpSuit)!;
      final isNS = nsPlayers.contains(winner.player);
      return GameState(
        hands: newHands,
        leader: winner.player,
        currentTrick: Trick.empty(),
        nsTricks: nsTricks + (isNS ? 1 : 0),
        ewTricks: ewTricks + (isNS ? 0 : 1),
        trumpSuit: trumpSuit,
      );
    }

    // 4. Trick still in progress
    return GameState(
      hands: newHands,
      leader: leader,
      currentTrick: newTrick,
      nsTricks: nsTricks,
      ewTricks: ewTricks,
      trumpSuit: trumpSuit,
    );
  }

  // ── State encoding for transposition table ────────────────────────────────

  /// Compact string key.  Hands are sorted for canonical form.
  String get key {
    final sb = StringBuffer();
    for (final p in playerOrder) {
      sb.write(p);
      sb.write(':');
      final sorted = List<CardModel>.from(hands[p]!)
        ..sort((a, b) {
          final sc = a.suit.compareTo(b.suit);
          return sc != 0 ? sc : a.rank.compareTo(b.rank);
        });
      for (final c in sorted) {
        sb.write(c.key);
      }
      sb.write('|');
    }
    sb.write('L:');
    sb.write(leader);
    sb.write('|TR:');
    sb.write(trumpSuit);
    sb.write('|T:');
    for (final p in currentTrick.plays) {
      sb.write(p.toString());
    }
    return sb.toString();
  }

  // ── Factories ─────────────────────────────────────────────────────────────

  factory GameState.initial({
    required List<CardModel> northHand,
    required List<CardModel> eastHand,
    required List<CardModel> southHand,
    required List<CardModel> westHand,
    required String leader,
    int trumpSuit = 4,
  }) {
    return GameState(
      hands: {
        'N': List<CardModel>.from(northHand),
        'E': List<CardModel>.from(eastHand),
        'S': List<CardModel>.from(southHand),
        'W': List<CardModel>.from(westHand),
      },
      leader: leader,
      currentTrick: Trick.empty(),
      nsTricks: 0,
      ewTricks: 0,
      trumpSuit: trumpSuit,
    );
  }

  @override
  String toString() =>
      'N:${hands['N']} E:${hands['E']} S:${hands['S']} W:${hands['W']} '
      'Leader:$leader NS:$nsTricks EW:$ewTricks';
}

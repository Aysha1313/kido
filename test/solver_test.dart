// ignore_for_file: avoid_print
import 'package:flutter_test/flutter_test.dart';
import 'package:trick_solver/models/card.dart';
import 'package:trick_solver/models/game_state.dart';
import 'package:trick_solver/models/move.dart';
import 'package:trick_solver/models/trick.dart';
import 'package:trick_solver/solver/alpha_beta.dart';
import 'package:trick_solver/solver/move_generator.dart';
import 'package:trick_solver/solver/puzzle_validator.dart';
import 'package:trick_solver/solver/trick_resolver.dart';

void main() {
  // ── Card Tests ─────────────────────────────────────────────────────────────
  group('CardModel', () {
    test('Ace of Spades properties', () {
      const c = CardModel('S', 14);
      expect(c.rankLabel, 'A');
      expect(c.suitSymbol, '♠');
      expect(c.fullName, 'Ace of Spades');
      expect(c.shortLabel, 'A♠');
    });

    test('King of Hearts properties', () {
      const c = CardModel('H', 13);
      expect(c.rankLabel, 'K');
      expect(c.suitSymbol, '♥');
      expect(c.fullName, 'King of Hearts');
    });

    test('Ten label', () {
      const c = CardModel('D', 10);
      expect(c.rankLabel, 'T');
    });

    test('Equality', () {
      expect(CardModel('S', 14), equals(CardModel('S', 14)));
      expect(CardModel('S', 14), isNot(equals(CardModel('H', 14))));
    });

    test('fromShort parses correctly', () {
      expect(CardModel.fromShort('AS'), equals(CardModel('S', 14)));
      expect(CardModel.fromShort('KH'), equals(CardModel('H', 13)));
      expect(CardModel.fromShort('TD'), equals(CardModel('D', 10)));
      expect(CardModel.fromShort('2C'), equals(CardModel('C', 2)));
    });
  });

  // ── Trick Tests ────────────────────────────────────────────────────────────
  group('Trick', () {
    test('Highest lead-suit card wins', () {
      final plays = [
        Move('N', CardModel('S', 7)),
        Move('E', CardModel('S', 9)),
        Move('S', CardModel('S', 14)),
        Move('W', CardModel('S', 3)),
      ];
      final trick = Trick(plays);
      expect(trick.winner!.player, 'S');
      expect(trick.winner!.card.rank, 14);
    });

    test('Off-suit card cannot win even if higher rank', () {
      final plays = [
        Move('N', CardModel('S', 5)),
        Move('E', CardModel('H', 14)), // Ace of Hearts — off suit
        Move('S', CardModel('S', 7)),
        Move('W', CardModel('S', 2)),
      ];
      final trick = Trick(plays);
      expect(trick.winner!.player, 'S'); // 7♠ beats 5♠ and 2♠
    });

    test('leadSuit is suit of first card', () {
      final t = Trick([Move('N', CardModel('H', 10))]);
      expect(t.leadSuit, 'H');
    });

    test('isComplete true when 4 plays', () {
      final t = Trick([
        Move('N', CardModel('S', 2)),
        Move('E', CardModel('S', 3)),
        Move('S', CardModel('S', 4)),
        Move('W', CardModel('S', 5)),
      ]);
      expect(t.isComplete, isTrue);
    });
  });

  // ── TrickResolver Tests ────────────────────────────────────────────────────
  group('TrickResolver', () {
    test('Resolves winner correctly', () {
      final plays = [
        Move('N', CardModel('C', 3)),
        Move('E', CardModel('C', 8)),
        Move('S', CardModel('C', 12)),
        Move('W', CardModel('C', 6)),
      ];
      expect(TrickResolver.winnerPlayer(plays), 'S');
    });
  });

  // ── MoveGenerator Tests ────────────────────────────────────────────────────
  group('MoveGenerator', () {
    test('Leader can play any card', () {
      final state = GameState.initial(
        northHand: [CardModel('S', 14), CardModel('H', 2)],
        eastHand: [CardModel('S', 2), CardModel('H', 3)],
        southHand: [CardModel('D', 2), CardModel('C', 2)],
        westHand: [CardModel('D', 3), CardModel('C', 3)],
        leader: 'N',
      );
      final moves = MoveGenerator.legalMoves(state);
      expect(moves.length, 2);
    });

    test('Must follow suit if possible', () {
      // North leads Spade; East has a Spade — must play it
      final state = GameState.initial(
        northHand: [CardModel('S', 14)],
        eastHand: [CardModel('S', 2), CardModel('H', 3)],
        southHand: [CardModel('D', 2)],
        westHand: [CardModel('D', 3)],
        leader: 'N',
      );
      // Apply North's lead
      final afterNorth = state.applyMove(Move('N', CardModel('S', 14)));
      final moves = MoveGenerator.legalMoves(afterNorth);
      // East must follow spades
      expect(moves.length, 1);
      expect(moves.first.card.suit, 'S');
    });

    test('Can play any card if void in lead suit', () {
      final state = GameState.initial(
        northHand: [CardModel('S', 14)],
        eastHand: [CardModel('H', 3), CardModel('D', 5)], // no spades
        southHand: [CardModel('D', 2)],
        westHand: [CardModel('D', 3)],
        leader: 'N',
      );
      final afterNorth = state.applyMove(Move('N', CardModel('S', 14)));
      final moves = MoveGenerator.legalMoves(afterNorth);
      expect(moves.length, 2); // H3 or D5
    });
  });

  // ── GameState Tests ────────────────────────────────────────────────────────
  group('GameState', () {
    test('Initial state is not terminal', () {
      final s = GameState.initial(
        northHand: [CardModel('S', 14)],
        eastHand: [CardModel('S', 2)],
        southHand: [CardModel('H', 14)],
        westHand: [CardModel('H', 2)],
        leader: 'N',
      );
      expect(s.isTerminal, isFalse);
    });

    test('After all cards played state is terminal', () {
      // 1 card each — play a full trick
      var s = GameState.initial(
        northHand: [CardModel('S', 14)],
        eastHand: [CardModel('S', 2)],
        southHand: [CardModel('S', 5)],
        westHand: [CardModel('S', 3)],
        leader: 'N',
      );
      s = s.applyMove(Move('N', CardModel('S', 14)));
      s = s.applyMove(Move('E', CardModel('S', 2)));
      s = s.applyMove(Move('S', CardModel('S', 5)));
      s = s.applyMove(Move('W', CardModel('S', 3)));
      expect(s.isTerminal, isTrue);
      expect(s.nsTricks, 1); // North (Ace) wins
    });

    test('NS tricks increment correctly', () {
      var s = GameState.initial(
        northHand: [CardModel('S', 14)],
        eastHand: [CardModel('S', 2)],
        southHand: [CardModel('S', 5)],
        westHand: [CardModel('S', 3)],
        leader: 'N',
      );
      s = s.applyMove(Move('N', CardModel('S', 14)));
      s = s.applyMove(Move('E', CardModel('S', 2)));
      s = s.applyMove(Move('S', CardModel('S', 5)));
      s = s.applyMove(Move('W', CardModel('S', 3)));
      expect(s.nsTricks, 1);
      expect(s.ewTricks, 0);
    });

    test('EW tricks increment when EW wins', () {
      var s = GameState.initial(
        northHand: [CardModel('S', 2)],
        eastHand: [CardModel('S', 14)], // East (EW) has Ace
        southHand: [CardModel('S', 3)],
        westHand: [CardModel('S', 4)],
        leader: 'N',
      );
      s = s.applyMove(Move('N', CardModel('S', 2)));
      s = s.applyMove(Move('E', CardModel('S', 14)));
      s = s.applyMove(Move('S', CardModel('S', 3)));
      s = s.applyMove(Move('W', CardModel('S', 4)));
      expect(s.nsTricks, 0);
      expect(s.ewTricks, 1);
    });

    test('Winner leads next trick', () {
      var s = GameState.initial(
        northHand: [CardModel('S', 2), CardModel('H', 2)],
        eastHand: [CardModel('S', 14), CardModel('H', 3)],
        southHand: [CardModel('S', 3), CardModel('H', 4)],
        westHand: [CardModel('S', 4), CardModel('H', 5)],
        leader: 'N',
      );
      s = s.applyMove(Move('N', CardModel('S', 2)));
      s = s.applyMove(Move('E', CardModel('S', 14))); // E wins
      s = s.applyMove(Move('S', CardModel('S', 3)));
      s = s.applyMove(Move('W', CardModel('S', 4)));
      expect(s.leader, 'E');
    });
  });

  // ── Solver Tests ───────────────────────────────────────────────────────────
  group('AlphaBetaSolver', () {
    test('NS wins 1-card deal with highest spade', () {
      // N has A♠, others have lower spades
      final state = GameState.initial(
        northHand: [CardModel('S', 14)],
        eastHand: [CardModel('S', 2)],
        southHand: [CardModel('H', 14)],
        westHand: [CardModel('H', 2)],
        leader: 'N',
      );
      final solver = AlphaBetaSolver();
      final result = solver.solve(state);
      expect(result.nsTricks, 1);
    });

    test('NS with all four aces wins 2-card deal', () {
      final state = GameState.initial(
        northHand: [CardModel('S', 14), CardModel('H', 14)],
        eastHand: [CardModel('S', 2), CardModel('H', 2)],
        southHand: [CardModel('D', 14), CardModel('C', 14)],
        westHand: [CardModel('D', 2), CardModel('C', 2)],
        leader: 'N',
      );
      final solver = AlphaBetaSolver();
      final result = solver.solve(state);
      expect(result.nsTricks, 2);
    });

    test('EW wins when they have all high cards', () {
      final state = GameState.initial(
        northHand: [CardModel('S', 2)],
        eastHand: [CardModel('S', 14)],
        southHand: [CardModel('H', 2)],
        westHand: [CardModel('H', 14)],
        leader: 'N',
      );
      final solver = AlphaBetaSolver();
      final result = solver.solve(state);
      expect(result.nsTricks, 0);
    });

    test('Solver provides a best move', () {
      final state = GameState.initial(
        northHand: [CardModel('S', 14), CardModel('H', 2)],
        eastHand: [CardModel('S', 2), CardModel('H', 3)],
        southHand: [CardModel('D', 14), CardModel('C', 2)],
        westHand: [CardModel('D', 2), CardModel('C', 3)],
        leader: 'N',
      );
      final solver = AlphaBetaSolver();
      final result = solver.solve(state);
      expect(result.bestMove, isNotNull);
      expect(result.bestMove!.player, 'N');
    });

    test('Principal line has correct number of moves for 2-card hand', () {
      final state = GameState.initial(
        northHand: [CardModel('S', 14), CardModel('H', 2)],
        eastHand: [CardModel('S', 2), CardModel('H', 3)],
        southHand: [CardModel('D', 14), CardModel('C', 2)],
        westHand: [CardModel('D', 2), CardModel('C', 3)],
        leader: 'N',
      );
      final solver = AlphaBetaSolver();
      final result = solver.solve(state);
      // 2 tricks × 4 players = 8 moves total
      expect(result.principalLine.length, 8);
    });
  });

  // ── PuzzleValidator Tests ──────────────────────────────────────────────────
  group('PuzzleValidator', () {
    test('canNorthSouthForce true when achievable', () {
      final state = GameState.initial(
        northHand: [CardModel('S', 14)],
        eastHand: [CardModel('S', 2)],
        southHand: [CardModel('H', 14)],
        westHand: [CardModel('H', 2)],
        leader: 'N',
      );
      final validator = PuzzleValidator();
      expect(validator.canNorthSouthForce(state, 1), isTrue);
    });

    test('canNorthSouthForce false when not achievable', () {
      // NS have only low cards
      final state = GameState.initial(
        northHand: [CardModel('S', 2)],
        eastHand: [CardModel('S', 14)],
        southHand: [CardModel('H', 2)],
        westHand: [CardModel('H', 14)],
        leader: 'N',
      );
      final validator = PuzzleValidator();
      expect(validator.canNorthSouthForce(state, 1), isFalse);
    });
  });

  // ── Performance Test ───────────────────────────────────────────────────────
  group('Performance', () {
    test('4-card hand solves within reasonable time', () {
      final state = GameState.initial(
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
        leader: 'N',
      );
      final solver = AlphaBetaSolver();
      final sw = Stopwatch()..start();
      final result = solver.solve(state);
      sw.stop();
      print('4-card solve: ${sw.elapsedMilliseconds}ms, '
          'nodes: ${solver.nodesSearched}, cache: ${solver.cacheSize}');
      expect(result.nsTricks, greaterThanOrEqualTo(0));
      expect(sw.elapsedMilliseconds, lessThan(5000)); // under 5 seconds
    });
  });
}

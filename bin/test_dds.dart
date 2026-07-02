import 'dart:io';
import 'package:trick_solver/models/card.dart';
import 'package:trick_solver/models/trick.dart';
import 'package:trick_solver/models/game_state.dart';
import 'package:trick_solver/solver/dds_solver.dart';
import 'package:trick_solver/models/move.dart';
import 'package:trick_solver/solver/play_engine.dart';
import 'package:trick_solver/models/completed_trick.dart';
import 'package:trick_solver/solver/move_generator.dart';

void main() {
  DdsSolver.instance.init();
  print('Is DDS running? ${DdsSolver.instance.isDdsAvailable}');

  // Scenario 1:
  final state1 = GameState.initial(
    northHand: [CardModel('H', 2), CardModel('H', 3), CardModel('H', 11)],
    eastHand: [CardModel('H', 6), CardModel('H', 7), CardModel('H', 14)],
    southHand: [CardModel('H', 4), CardModel('H', 9), CardModel('H', 12)],
    westHand: [CardModel('H', 8), CardModel('H', 10), CardModel('H', 13)],
    leader: 'N',
  );

  print('\n--- Scenario 1 Analysis ---');
  final result1 = DdsSolver.instance.solve(state1);
  print('Initial Optimal NS Tricks: ${result1.nsTricks}');
  // Fallback solver doesn't populate candidates natively in SolveResult.
  // We can manually evaluate each legal move to see its score.
  final initialMoves = MoveGenerator.legalMoves(state1);
  for (final m in initialMoves) {
    final stateAfter = state1.applyMove(m);
    final score = DdsSolver.instance.solve(stateAfter).nsTricks;
    print('${m.card.shortLabel}: NS makes ${score}');
  }

  // Scenario 2:
  final state2 = GameState.initial(
    northHand: [CardModel('H', 8), CardModel('H', 12), CardModel('H', 14)],
    eastHand: [CardModel('H', 9), CardModel('H', 11), CardModel('H', 13)],
    southHand: [CardModel('H', 4), CardModel('H', 5), CardModel('H', 7)],
    westHand: [CardModel('H', 3), CardModel('H', 6), CardModel('H', 10)],
    leader: 'W',
  );

  print('\n--- Scenario 2 Analysis ---');
  final result2 = DdsSolver.instance.solve(state2);
  print('Initial Optimal NS Tricks: ${result2.nsTricks}');
  for (final entry in result2.candidates) {
    print('${entry.move.card.shortLabel}: NS makes ${entry.nsTricks}');
  }

  // Play Trick 1: N: 3H, E: AH
  var s1 = state1;
  s1 = s1.applyMove(Move('N', CardModel('H', 3)));
  s1 = s1.applyMove(Move('E', CardModel('H', 14)));
  
  print('\nAfter N plays 3H, E plays AH. South to move:');
  final sMoves = MoveGenerator.legalMoves(s1);
  for (final m in sMoves) {
    final stateAfter = s1.applyMove(m);
    final score = DdsSolver.instance.solve(stateAfter).nsTricks;
    print('${m.card.shortLabel}: NS makes ${score}');
  }

  // Play Trick 1: W 10H, N 8H, E 9H, S 4H
  var s3 = state2;
  s3 = s3.applyMove(Move('W', CardModel('H', 10)));
  print('\nAfter W plays 10H:');
  var r3 = DdsSolver.instance.solve(s3);
  for (final entry in r3.candidates) print('${entry.move.card.shortLabel}: NS makes ${entry.nsTricks}');

  s3 = s3.applyMove(Move('N', CardModel('H', 8)));
  s3 = s3.applyMove(Move('E', CardModel('H', 9)));
  s3 = s3.applyMove(Move('S', CardModel('H', 4)));
  
  print('\nAfter Trick 1 (W wins). New leader: ${s3.currentPlayer}');
  r3 = DdsSolver.instance.solve(s3);
  print('Optimal NS Tricks from here: ${r3.nsTricks}');

  exit(0);
}

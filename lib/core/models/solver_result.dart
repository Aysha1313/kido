import 'move.dart';

class SolverResult {
  const SolverResult({
    required this.canForceTarget,
    required this.targetTricks,
    required this.maximumNorthSouthTricks,
    required this.bestOpeningMove,
    required this.principalVariation,
    required this.nodesExplored,
    required this.cacheHits,
    required this.elapsed,
    required this.transpositionTableSize,
  });

  final bool canForceTarget;
  final int targetTricks;
  final int maximumNorthSouthTricks;
  final Move? bestOpeningMove;
  final List<Move> principalVariation;
  final int nodesExplored;
  final int cacheHits;
  final Duration elapsed;
  final int transpositionTableSize;
}
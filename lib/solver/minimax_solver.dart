import '../core/models/game_state.dart';
import '../core/models/move.dart';
import '../core/models/player.dart';
import '../core/models/solver_result.dart';
import 'cancellation_token.dart';
import 'move_generator.dart';
import 'transposition_table.dart';

class MinimaxSolver {
  MinimaxSolver({MoveGenerator? moveGenerator, TranspositionTable? transpositionTable})
      : _moveGenerator = moveGenerator ?? MoveGenerator(),
        _transpositionTable = transpositionTable ?? TranspositionTable();

  final MoveGenerator _moveGenerator;
  final TranspositionTable _transpositionTable;

  SolverResult solve(GameState initialState, {CancellationToken? cancellationToken}) {
    final token = cancellationToken ?? CancellationToken();
    final start = DateTime.now();
    _transpositionTable.clear();

    final search = _search(initialState, token);
    final elapsed = DateTime.now().difference(start);

    return SolverResult(
      canForceTarget: initialState.nsTricks + search.value >= initialState.targetTricks,
      targetTricks: initialState.targetTricks,
      maximumNorthSouthTricks: initialState.nsTricks + search.value,
      bestOpeningMove: search.bestMove,
      principalVariation: search.principalVariation,
      nodesExplored: search.nodesExplored,
      cacheHits: _transpositionTable.hits,
      elapsed: elapsed,
      transpositionTableSize: _transpositionTable.size,
    );
  }

  SearchResult _search(GameState state, CancellationToken token) {
    if (token.isCancelled) {
      return SearchResult(value: 0, bestMove: null, principalVariation: const [], nodesExplored: 0);
    }

    if (state.isTerminal) {
      return SearchResult(value: 0, bestMove: null, principalVariation: const [], nodesExplored: 1);
    }

    final cached = _transpositionTable.lookup(state, depthRemaining: state.remainingTrickCount);
    if (cached != null) {
      return SearchResult(
        value: cached.value,
        bestMove: cached.bestMove,
        principalVariation: cached.principalVariation,
        nodesExplored: 0,
      );
    }

    final legalMoves = _moveGenerator.generateLegalMoves(state);
    var bestValue = state.currentPlayer.isNorthSouth ? -1 << 30 : 1 << 30;
    Move? bestMove;
    var bestLine = const <Move>[];
    var nodesExplored = 1;

    for (final move in legalMoves) {
      if (token.isCancelled) {
        break;
      }

      final childState = state.playMove(move);
      final delta = childState.nsTricks - state.nsTricks;
      final childResult = _search(childState, token);
      final score = delta + childResult.value;
      nodesExplored += childResult.nodesExplored;

      final isBetter = state.currentPlayer.isNorthSouth ? score > bestValue : score < bestValue;
      if (isBetter) {
        bestValue = score;
        bestMove = move;
        bestLine = [move, ...childResult.principalVariation];
      }
    }

    _transpositionTable.store(
      state: state,
      depthRemaining: state.remainingTrickCount,
      value: bestValue,
      bestMove: bestMove,
      principalVariation: bestLine,
    );

    return SearchResult(
      value: bestValue,
      bestMove: bestMove,
      principalVariation: bestLine,
      nodesExplored: nodesExplored,
    );
  }
}

class SearchResult {
  const SearchResult({
    required this.value,
    required this.bestMove,
    required this.principalVariation,
    required this.nodesExplored,
  });

  final int value;
  final Move? bestMove;
  final List<Move> principalVariation;
  final int nodesExplored;
}
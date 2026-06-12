import '../models/game_state.dart';
import '../models/move.dart';
import 'move_generator.dart';
import 'transposition_table.dart';

/// Result of a solve operation
class SolveResult {
  final int nsTricks; // best achievable NS trick count
  final Move? bestMove; // best first move for the current player
  final List<Move> principalLine; // optimal play sequence

  const SolveResult({
    required this.nsTricks,
    this.bestMove,
    required this.principalLine,
  });

  @override
  String toString() =>
      'SolveResult(nsTricks: $nsTricks, bestMove: $bestMove, '
      'line: ${principalLine.map((m) => m.toString()).join(" → ")})';
}

/// Alpha-Beta pruned minimax solver with transposition table.
///
/// NS = maximizing player (wants max tricks)
/// EW = minimizing player (wants min NS tricks)
class AlphaBetaSolver {
  final TranspositionTable _tt = TranspositionTable();
  int _nodes = 0; // stats

  int get nodesSearched => _nodes;
  int get cacheSize => _tt.size;

  void clearCache() {
    _tt.clear();
    _nodes = 0;
  }

  // ── Public API ───────────────────────────────────────────────────────────

  /// Solve from [state] and return the optimal NS trick count + best first move.
  SolveResult solve(GameState state) {
    _nodes = 0;
    final principalLine = <Move>[];
    final score = _alphaBeta(
      state,
      alpha: -1,
      beta: 14,
      principalLine: principalLine,
    );
    final bestMove = principalLine.isNotEmpty ? principalLine.first : null;
    return SolveResult(
      nsTricks: score,
      bestMove: bestMove,
      principalLine: principalLine,
    );
  }

  // ── Core alpha-beta ───────────────────────────────────────────────────────

  int _alphaBeta(
    GameState state, {
    required int alpha,
    required int beta,
    required List<Move> principalLine,
  }) {
    _nodes++;

    // Terminal: return NS tricks won
    if (state.isTerminal) return state.nsTricks;

    // Transposition table lookup
    final key = state.key;
    final cached = _tt.get(key);
    if (cached != null) return cached;

    // Remaining tricks upper-bound (to prune early)
    final maxRemaining = _remainingTricks(state);

    final moves = MoveGenerator.legalMoves(state);
    final isMaximizing = state.isNSTurn;

    int bestScore;
    final childLine = <Move>[];

    if (isMaximizing) {
      bestScore = -1;
      for (final move in moves) {
        childLine.clear();
        final child = state.applyMove(move);

        // Bound: even if NS win every remaining trick, won't beat beta
        if (child.nsTricks + maxRemaining <= alpha) continue;

        final score = _alphaBeta(
          child,
          alpha: alpha,
          beta: beta,
          principalLine: childLine,
        );
        if (score > bestScore) {
          bestScore = score;
          principalLine
            ..clear()
            ..add(move)
            ..addAll(childLine);
        }
        if (bestScore > alpha) alpha = bestScore;
        if (alpha >= beta) break; // β cutoff
      }
    } else {
      bestScore = 14;
      for (final move in moves) {
        childLine.clear();
        final child = state.applyMove(move);

        // Bound: even if EW win every remaining trick, NS tricks won't beat alpha
        if (child.nsTricks >= beta) {
          bestScore = child.nsTricks;
          principalLine
            ..clear()
            ..add(move)
            ..addAll(childLine);
          break;
        }

        final score = _alphaBeta(
          child,
          alpha: alpha,
          beta: beta,
          principalLine: childLine,
        );
        if (score < bestScore) {
          bestScore = score;
          principalLine
            ..clear()
            ..add(move)
            ..addAll(childLine);
        }
        if (bestScore < beta) beta = bestScore;
        if (beta <= alpha) break; // α cutoff
      }
    }

    _tt.put(key, bestScore);
    return bestScore;
  }

  /// Number of tricks still to be played (including current partial trick)
  int _remainingTricks(GameState state) {
    int cards = 0;
    for (final h in state.hands.values) {
      cards += h.length;
    }
    cards += state.currentTrick.plays.length;
    // Each trick = 4 cards
    return (cards / 4).ceil();
  }
}

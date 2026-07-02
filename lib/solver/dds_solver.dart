import 'package:flutter/foundation.dart';
import '../models/game_state.dart';
import '../models/move.dart';
import 'dds_bridge.dart';
import 'alpha_beta.dart'; // fallback

// ─────────────────────────────────────────────────────────────────────────────
// DdsSolver — unified solver that uses Bo Haglund's DDS engine via FFI.
// Falls back to the pure-Dart alpha-beta if DDS is unavailable.
// ─────────────────────────────────────────────────────────────────────────────

/// Unified result from either DDS or the Dart fallback solver.
class SolveResult {
  /// Best NS tricks achievable under optimal play from both sides.
  final int nsTricks;

  /// Best opening move for the current player (null if terminal).
  final Move? bestMove;

  /// All candidate moves with their scores (DDS-only; empty for fallback).
  final List<DdsCandidate> candidates;

  /// Principal variation line (Dart fallback only; empty for DDS).
  final List<Move> principalLine;

  /// Number of nodes searched (DDS) or minimax nodes (fallback).
  final int nodes;

  /// Milliseconds elapsed.
  final int elapsedMs;

  /// True if the result came from the real DDS engine.
  final bool fromDds;

  const SolveResult({
    required this.nsTricks,
    this.bestMove,
    this.candidates = const [],
    this.principalLine = const [],
    this.nodes = 0,
    this.elapsedMs = 0,
    this.fromDds = false,
  });

  @override
  String toString() =>
      'SolveResult(nsTricks: $nsTricks, bestMove: $bestMove, '
      'fromDds: $fromDds, nodes: $nodes, ${elapsedMs}ms)';
}

// ─────────────────────────────────────────────────────────────────────────────

class DdsSolver {
  static final DdsSolver instance = DdsSolver._();
  DdsSolver._();

  bool _ddsAvailable = false;
  bool _ddsChecked = false;

  /// Initialise DDS engine.  Call once at app startup.
  void init() {
    if (_ddsChecked) return;
    _ddsChecked = true;
    try {
      DdsBridge.instance.init();
      _ddsAvailable = true;
      debugPrint('[DdsSolver] ✅ DDS loaded — using Bo Haglund DDS engine');
    } catch (e) {
      _ddsAvailable = false;
      debugPrint('[DdsSolver] ⚠️  DDS FAILED ($e) — falling back to Dart AlphaBeta');
    }
  }

  bool get isDdsAvailable => _ddsAvailable;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Solve [state] returning best NS trick count and best move.
  SolveResult solve(GameState state) {
    final sw = Stopwatch()..start();

    if (_ddsAvailable) {
      try {
        debugPrint('[DdsSolver] → DDS solve called');
        final r = DdsBridge.instance.solve(state);
        sw.stop();
        debugPrint('[DdsSolver] ✅ DDS result: ${r.nsTricks} NS tricks, '
            '${r.candidates.length} candidates, ${sw.elapsedMilliseconds}ms');
        return SolveResult(
          nsTricks: r.nsTricks,
          bestMove: r.bestMove,
          candidates: r.candidates,
          nodes: r.nodes,
          elapsedMs: sw.elapsedMilliseconds,
          fromDds: true,
        );
      } catch (e) {
        debugPrint('[DdsSolver] ❌ DDS call failed ($e) — falling back to AlphaBeta');
      }
    }

    // ── Dart fallback ────────────────────────────────────────────────────────
    debugPrint('[DdsSolver] → AlphaBeta fallback solve called');
    final fallback = AlphaBetaSolver();
    final fr = fallback.solve(state);
    sw.stop();
    debugPrint('[DdsSolver] ✅ AlphaBeta result: ${fr.nsTricks} NS tricks, '
        '${fallback.nodesSearched} nodes, ${sw.elapsedMilliseconds}ms');
    return SolveResult(
      nsTricks: fr.nsTricks,
      bestMove: fr.bestMove,
      principalLine: fr.principalLine,
      nodes: fallback.nodesSearched,
      elapsedMs: sw.elapsedMilliseconds,
      fromDds: false,
    );
  }

  /// Just return the optimal NS trick count — faster (solutions=1).
  int solveCount(GameState state) {
    if (_ddsAvailable) {
      try {
        debugPrint('[DdsSolver] → DDS solveCount called');
        final count = DdsBridge.instance.solveCount(state);
        debugPrint('[DdsSolver] ✅ DDS solveCount = $count');
        return count;
      } catch (e) {
        debugPrint('[DdsSolver] ❌ DDS solveCount failed ($e) — AlphaBeta fallback');
      }
    }
    debugPrint('[DdsSolver] → AlphaBeta solveCount fallback');
    final count = AlphaBetaSolver().solve(state).nsTricks;
    debugPrint('[DdsSolver] ✅ AlphaBeta solveCount = $count');
    return count;
  }

  void dispose() {
    if (_ddsAvailable) DdsBridge.instance.dispose();
  }
}

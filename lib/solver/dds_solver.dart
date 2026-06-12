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
    } catch (e) {
      _ddsAvailable = false;
      // Will use Dart fallback
    }
  }

  bool get isDdsAvailable => _ddsAvailable;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Solve [state] returning best NS trick count and best move.
  SolveResult solve(GameState state) {
    final sw = Stopwatch()..start();

    if (_ddsAvailable) {
      try {
        final r = DdsBridge.instance.solve(state);
        sw.stop();
        return SolveResult(
          nsTricks: r.nsTricks,
          bestMove: r.bestMove,
          candidates: r.candidates,
          nodes: r.nodes,
          elapsedMs: sw.elapsedMilliseconds,
          fromDds: true,
        );
      } catch (e) {
        // DDS call failed (e.g. invalid state) — fall through to Dart solver
      }
    }

    // ── Dart fallback ────────────────────────────────────────────────────────
    final fallback = AlphaBetaSolver();
    final fr = fallback.solve(state);
    sw.stop();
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
        return DdsBridge.instance.solveCount(state);
      } catch (_) {
        // fall through
      }
    }
    return AlphaBetaSolver().solve(state).nsTricks;
  }

  void dispose() {
    if (_ddsAvailable) DdsBridge.instance.dispose();
  }
}

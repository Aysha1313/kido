import '../models/game_state.dart';
import 'dds_solver.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PuzzleValidator — validates whether NS can force a target number of tricks.
// Uses the DDS engine (or Dart fallback) for perfect double-dummy analysis.
// ─────────────────────────────────────────────────────────────────────────────

class PuzzleValidator {
  final DdsSolver _solver = DdsSolver.instance;

  /// Returns true if NS can force at least [target] tricks from [state].
  bool canNorthSouthForce(GameState state, int target) {
    final result = _solver.solve(state);
    return result.nsTricks >= target;
  }

  /// Full solve returning [SolveResult] with best move and all candidates.
  SolveResult fullSolve(GameState state) {
    return _solver.solve(state);
  }

  int get lastNodesSearched => 0; // DDS doesn't expose this via this API
  bool get isDdsActive => _solver.isDdsAvailable;
}

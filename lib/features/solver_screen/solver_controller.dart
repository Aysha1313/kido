import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/game_state.dart';
import '../../solver/alpha_beta_solver.dart';
import '../../solver/cancellation_token.dart';
import 'solver_state.dart';

class SolverController extends StateNotifier<SolverState> {
  SolverController() : super(SolverState.idle());

  final AlphaBetaSolver _solver = AlphaBetaSolver();
  CancellationToken? _token;

  Future<void> solve(GameState gameState) async {
    _token?.cancel();
    final token = CancellationToken();
    _token = token;
    state = state.copyWith(isRunning: true);

    try {
      await Future<void>.delayed(Duration.zero);
      final result = _solver.solve(gameState, cancellationToken: token);
      if (token.isCancelled) {
        state = state.copyWith(isRunning: false);
        return;
      }
      state = state.copyWith(isRunning: false, result: result);
    } catch (error) {
      state = state.copyWith(isRunning: false, errorMessage: error.toString());
    }
  }

  void cancel() {
    _token?.cancel();
    state = state.copyWith(isRunning: false);
  }
}
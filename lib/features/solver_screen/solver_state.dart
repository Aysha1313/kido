import '../../core/models/solver_result.dart';

class SolverState {
  const SolverState({
    required this.isRunning,
    required this.result,
    required this.errorMessage,
  });

  final bool isRunning;
  final SolverResult? result;
  final String? errorMessage;

  factory SolverState.idle() => const SolverState(
        isRunning: false,
        result: null,
        errorMessage: null,
      );

  SolverState copyWith({
    bool? isRunning,
    SolverResult? result,
    String? errorMessage,
  }) {
    return SolverState(
      isRunning: isRunning ?? this.isRunning,
      result: result ?? this.result,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
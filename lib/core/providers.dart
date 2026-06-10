import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/puzzle_editor/puzzle_editor_controller.dart';
import '../features/puzzle_editor/puzzle_editor_state.dart';
import '../features/solver_screen/solver_controller.dart';
import '../features/solver_screen/solver_state.dart';
import '../services/puzzle_storage_service.dart';
import 'models/puzzle_snapshot.dart';

final puzzleStorageServiceProvider = Provider<PuzzleStorageService>((ref) {
  return PuzzleStorageService();
});

final puzzleEditorControllerProvider =
    StateNotifierProvider<PuzzleEditorController, PuzzleEditorState>((ref) {
  return PuzzleEditorController();
});

final solverControllerProvider =
    StateNotifierProvider<SolverController, SolverState>((ref) {
  return SolverController();
});

final recentPuzzlesProvider = FutureProvider<List<PuzzleSnapshot>>((ref) async {
  return ref.read(puzzleStorageServiceProvider).loadRecent();
});
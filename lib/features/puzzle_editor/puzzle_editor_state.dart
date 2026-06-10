import '../../core/models/game_state.dart';
import '../../solver/puzzle_validator.dart';

class PuzzleEditorState {
  const PuzzleEditorState({
    required this.title,
    required this.notes,
    required this.gameState,
    required this.validation,
    required this.selectedPlayerIndex,
  });

  final String title;
  final String notes;
  final GameState gameState;
  final PuzzleValidationResult validation;
  final int selectedPlayerIndex;

  PuzzleEditorState copyWith({
    String? title,
    String? notes,
    GameState? gameState,
    PuzzleValidationResult? validation,
    int? selectedPlayerIndex,
  }) {
    return PuzzleEditorState(
      title: title ?? this.title,
      notes: notes ?? this.notes,
      gameState: gameState ?? this.gameState,
      validation: validation ?? this.validation,
      selectedPlayerIndex: selectedPlayerIndex ?? this.selectedPlayerIndex,
    );
  }
}
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/card.dart';
import '../../core/models/game_state.dart';
import '../../core/models/player.dart';
import '../../core/models/puzzle_snapshot.dart';
import '../../core/utils/bit_utils.dart';
import '../../solver/puzzle_validator.dart';
import 'puzzle_editor_state.dart';

class PuzzleEditorController extends StateNotifier<PuzzleEditorState> {
  PuzzleEditorController()
      : super(
          PuzzleEditorState(
            title: 'Untitled Puzzle',
            notes: '',
            gameState: GameState.empty(),
            validation: const PuzzleValidationResult(isValid: true, issues: []),
            selectedPlayerIndex: Player.north.index,
          ),
        ) {
    _refreshValidation();
  }

  final PuzzleValidator _validator = PuzzleValidator();

  Player get selectedPlayer => Player.values[state.selectedPlayerIndex];

  void reset() {
    state = PuzzleEditorState(
      title: 'Untitled Puzzle',
      notes: '',
      gameState: GameState.empty(),
      validation: const PuzzleValidationResult(isValid: true, issues: []),
      selectedPlayerIndex: Player.north.index,
    );
    _refreshValidation();
  }

  void loadSnapshot(PuzzleSnapshot snapshot) {
    state = state.copyWith(
      title: snapshot.name,
      notes: snapshot.notes,
      gameState: snapshot.state,
      selectedPlayerIndex: snapshot.state.currentPlayer.index,
    );
    _refreshValidation();
  }

  void selectPlayer(Player player) {
    state = state.copyWith(selectedPlayerIndex: player.index);
  }

  void setTitle(String title) {
    state = state.copyWith(title: title);
  }

  void setNotes(String notes) {
    state = state.copyWith(notes: notes);
  }

  void setLeader(Player leader) {
    state = state.copyWith(gameState: state.gameState.copyWith(leader: leader));
    _refreshValidation();
  }

  void setTargetTricks(int targetTricks) {
    state = state.copyWith(gameState: state.gameState.copyWith(targetTricks: targetTricks));
    _refreshValidation();
  }

  void assignCard(Card card) {
    final player = selectedPlayer;
    final currentMask = state.gameState.handMask(player);
    final alreadyOwned = BitUtils.contains(currentMask, card.index);

    final cleared = _clearCardEverywhere(state.gameState, card.index);
    final updatedMask = alreadyOwned ? BitUtils.clearBit(currentMask, card.index) : BitUtils.setBit(cleared.$1, card.index);

    final updatedGameState = _replaceHand(cleared.$2, player, updatedMask);
    state = state.copyWith(gameState: updatedGameState);
    _refreshValidation();
  }

  void removeCard(Card card) {
    final updated = _clearCardEverywhere(state.gameState, card.index);
    state = state.copyWith(gameState: updated.$2);
    _refreshValidation();
  }

  void _refreshValidation() {
    state = state.copyWith(validation: _validator.validate(state.gameState));
  }

  (int, GameState) _clearCardEverywhere(GameState gameState, int cardIndex) {
    final north = BitUtils.clearBit(gameState.northHand, cardIndex);
    final east = BitUtils.clearBit(gameState.eastHand, cardIndex);
    final south = BitUtils.clearBit(gameState.southHand, cardIndex);
    final west = BitUtils.clearBit(gameState.westHand, cardIndex);
    return (
      0,
      gameState.copyWith(
        northHand: north,
        eastHand: east,
        southHand: south,
        westHand: west,
      ),
    );
  }

  GameState _replaceHand(GameState gameState, Player player, int mask) {
    return switch (player) {
      Player.north => gameState.copyWith(northHand: mask),
      Player.east => gameState.copyWith(eastHand: mask),
      Player.south => gameState.copyWith(southHand: mask),
      Player.west => gameState.copyWith(westHand: mask),
    };
  }
}
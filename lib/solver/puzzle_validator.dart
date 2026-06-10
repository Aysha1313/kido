import '../core/models/card.dart';
import '../core/models/game_state.dart';
import '../core/models/player.dart';
import '../core/utils/bit_utils.dart';

class PuzzleValidationResult {
  const PuzzleValidationResult({required this.isValid, required this.issues});

  final bool isValid;
  final List<String> issues;
}

class PuzzleValidator {
  PuzzleValidationResult validate(GameState state) {
    final issues = <String>[];

    _checkOverlap(state.northHand, state.eastHand, 'North', 'East', issues);
    _checkOverlap(state.northHand, state.southHand, 'North', 'South', issues);
    _checkOverlap(state.northHand, state.westHand, 'North', 'West', issues);
    _checkOverlap(state.eastHand, state.southHand, 'East', 'South', issues);
    _checkOverlap(state.eastHand, state.westHand, 'East', 'West', issues);
    _checkOverlap(state.southHand, state.westHand, 'South', 'West', issues);

    if (state.currentTrick.length > Player.values.length - 1) {
      issues.add('Current trick cannot contain more than three cards before completion.');
    }

    final totalCards =
        BitUtils.popCount(state.northHand) +
        BitUtils.popCount(state.eastHand) +
        BitUtils.popCount(state.southHand) +
        BitUtils.popCount(state.westHand) +
        state.currentTrick.length;

    if (totalCards % Player.values.length != 0) {
      issues.add('Total cards must be divisible by four.');
    }

    final expectedPlayer = Player.values[(state.leader.index + state.currentTrick.length) % Player.values.length];
    if (state.currentTrick.isNotEmpty && state.currentTrick.last.player != expectedPlayer.previousCounterClockwise) {
      issues.add('The current trick turn order is inconsistent with the leader.');
    }

    for (var index = 0; index < state.currentTrick.length; index++) {
      final expected = Player.values[(state.leader.index + index) % Player.values.length];
      if (state.currentTrick[index].player != expected) {
        issues.add('Current trick card ${index + 1} should belong to ${expected.displayName}.');
        break;
      }
    }

    final totalTricks = totalCards ~/ Player.values.length;
    if (state.targetTricks < 0 || state.targetTricks > totalTricks) {
      issues.add('Target tricks must be between 0 and $totalTricks.');
    }

    final duplicateProblem = _findDuplicateCardConflict(state);
    if (duplicateProblem != null) {
      issues.add(duplicateProblem);
    }

    return PuzzleValidationResult(isValid: issues.isEmpty, issues: issues);
  }

  String? _findDuplicateCardConflict(GameState state) {
    final seen = <int>{};
    for (final player in Player.values) {
      for (final cardIndex in _indicesFromMask(state.handMask(player))) {
        if (!seen.add(cardIndex)) {
          return 'Duplicate card detected across hands: ${Card.fromIndex(cardIndex).label}.';
        }
      }
    }
    for (final move in state.currentTrick) {
      if (!seen.add(move.card.index)) {
        return 'Duplicate card detected between the current trick and a hand: ${move.card.label}.';
      }
    }
    return null;
  }

  void _checkOverlap(int left, int right, String leftLabel, String rightLabel, List<String> issues) {
    if ((left & right) != 0) {
      issues.add('Duplicate cards detected between $leftLabel and $rightLabel hands.');
    }
  }

  Iterable<int> _indicesFromMask(int mask) sync* {
    var remaining = mask;
    while (remaining != 0) {
      final lsb = remaining & -remaining;
      yield lsb.bitLength - 1;
      remaining ^= lsb;
    }
  }
}
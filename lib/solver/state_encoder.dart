import '../core/models/game_state.dart';
import '../core/models/player.dart';

class StateEncoding {
  const StateEncoding({required this.hash, required this.signature});

  final int hash;
  final String signature;
}

class StateEncoder {
  static final List<List<int>> _handTokens = List.generate(
    Player.values.length,
    (playerIndex) => List.generate(52, (cardIndex) => _splitMix64((playerIndex + 1) * 101 + cardIndex + 1)),
  );

  static final List<int> _leaderTokens =
      List.generate(Player.values.length, (index) => _splitMix64(1000 + index));

  static final List<int> _turnTokens =
      List.generate(Player.values.length, (index) => _splitMix64(2000 + index));

  static final List<List<int>> _trickTokens = List.generate(
    4,
    (slot) => List.generate(52, (cardIndex) => _splitMix64(3000 + slot * 67 + cardIndex)),
  );

  static StateEncoding encode(GameState state) {
    var hash = 0;
    final buffer = StringBuffer()
      ..write(state.northHand)
      ..write('|')
      ..write(state.eastHand)
      ..write('|')
      ..write(state.southHand)
      ..write('|')
      ..write(state.westHand)
      ..write('|')
      ..write(state.leader.index)
      ..write('|');

    hash ^= _leaderTokens[state.leader.index];
    hash ^= _turnTokens[state.currentPlayer.index];

    for (final player in Player.values) {
      final mask = state.handMask(player);
      buffer.write(mask);
      buffer.write('|');
      for (final cardIndex in _indicesFromMask(mask)) {
        hash ^= _handTokens[player.index][cardIndex];
      }
    }

    for (var slot = 0; slot < state.currentTrick.length; slot++) {
      final move = state.currentTrick[slot];
      buffer
        ..write(move.player.index)
        ..write(':')
        ..write(move.card.index)
        ..write('|');
      hash ^= _trickTokens[slot][move.card.index];
    }

    return StateEncoding(hash: hash, signature: buffer.toString());
  }

  static Iterable<int> _indicesFromMask(int mask) sync* {
    var remaining = mask;
    while (remaining != 0) {
      final lsb = remaining & -remaining;
      yield lsb.bitLength - 1;
      remaining ^= lsb;
    }
  }

  static int _splitMix64(int seed) {
    var z = seed + 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
  }
}
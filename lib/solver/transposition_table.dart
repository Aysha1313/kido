import '../core/models/game_state.dart';
import '../core/models/move.dart';
import 'state_encoder.dart';

class TranspositionEntry {
  const TranspositionEntry({
    required this.encoding,
    required this.depthRemaining,
    required this.value,
    required this.bestMove,
    required this.principalVariation,
  });

  final StateEncoding encoding;
  final int depthRemaining;
  final int value;
  final Move? bestMove;
  final List<Move> principalVariation;
}

class TranspositionTable {
  final Map<int, TranspositionEntry> _entries = <int, TranspositionEntry>{};

  int hits = 0;
  int stores = 0;

  TranspositionEntry? lookup(GameState state, {int? depthRemaining}) {
    final encoding = StateEncoder.encode(state);
    final entry = _entries[encoding.hash];
    if (entry == null || entry.encoding.signature != encoding.signature) {
      return null;
    }
    if (depthRemaining != null && entry.depthRemaining < depthRemaining) {
      return null;
    }
    hits += 1;
    return entry;
  }

  void store({
    required GameState state,
    required int depthRemaining,
    required int value,
    required Move? bestMove,
    required List<Move> principalVariation,
  }) {
    final encoding = StateEncoder.encode(state);
    _entries[encoding.hash] = TranspositionEntry(
      encoding: encoding,
      depthRemaining: depthRemaining,
      value: value,
      bestMove: bestMove,
      principalVariation: List<Move>.unmodifiable(principalVariation),
    );
    stores += 1;
  }

  void clear() {
    _entries.clear();
    hits = 0;
    stores = 0;
  }

  int get size => _entries.length;
}
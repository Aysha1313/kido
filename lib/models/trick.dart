import 'move.dart';

/// Represents a single completed or in-progress trick.
class Trick {
  final List<Move> plays; // in order played (leader first)

  const Trick(this.plays);

  /// Empty trick
  factory Trick.empty() => const Trick([]);

  /// Add a play, returning a new Trick (immutable)
  Trick withPlay(Move m) => Trick([...plays, m]);

  /// True when 4 cards have been played
  bool get isComplete => plays.length == 4;

  /// Lead suit — suit of the first card played
  String? get leadSuit => plays.isEmpty ? null : plays.first.card.suit;

  /// Determine the winning Move of a completed trick.
  /// Highest rank of lead-suit card wins.
  Move? get winner {
    if (!isComplete) return null;
    final ls = leadSuit!;
    Move best = plays.first;
    for (final p in plays.skip(1)) {
      if (p.card.suit == ls && p.card.rank > best.card.rank) {
        best = p;
      }
    }
    return best;
  }

  @override
  String toString() => plays.map((m) => m.toString()).join(' ');
}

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
  /// [trumpSuitInt] corresponds to 0=S, 1=H, 2=D, 3=C, 4=NT
  Move? winner(int trumpSuitInt) {
    if (!isComplete) return null;
    final ls = leadSuit!;
    final trumpStr = trumpSuitInt >= 0 && trumpSuitInt < 4 
        ? ['S', 'H', 'D', 'C'][trumpSuitInt] 
        : null;

    Move best = plays.first;
    bool bestIsTrump = (trumpStr != null && best.card.suit == trumpStr);

    for (final p in plays.skip(1)) {
      final isTrump = (trumpStr != null && p.card.suit == trumpStr);
      
      if (isTrump && !bestIsTrump) {
        // First trump played beats any non-trump
        best = p;
        bestIsTrump = true;
      } else if (isTrump && bestIsTrump) {
        // Higher trump beats lower trump
        if (p.card.rank > best.card.rank) {
          best = p;
        }
      } else if (!bestIsTrump && p.card.suit == ls) {
        // If no trumps are in play, highest lead suit wins
        if (p.card.rank > best.card.rank) {
          best = p;
        }
      }
    }
    return best;
  }

  @override
  String toString() => plays.map((m) => m.toString()).join(' ');
}

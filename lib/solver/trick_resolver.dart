import '../models/card.dart';
import '../models/move.dart';
import '../models/trick.dart';

/// Resolves a completed trick to find the winner.
class TrickResolver {
  /// Given 4 [Move]s in play order (leader first), return the winning [Move].
  static Move resolve(List<Move> plays) {
    assert(plays.length == 4, 'A trick must have exactly 4 plays.');
    final trick = Trick(plays);
    return trick.winner!;
  }

  /// Determine winner player name from a completed trick
  static String winnerPlayer(List<Move> plays) => resolve(plays).player;

  /// Given plays and lead suit, find the current winning card index
  static int currentWinnerIndex(List<Move> plays, String leadSuit) {
    int bestIdx = 0;
    for (int i = 1; i < plays.length; i++) {
      final best = plays[bestIdx].card;
      final curr = plays[i].card;
      if (curr.suit == leadSuit && curr.rank > best.rank) {
        bestIdx = i;
      }
    }
    return bestIdx;
  }
}

import '../core/models/card.dart';
import '../core/models/move.dart';
import '../core/models/player.dart';

class TrickResolver {
  static Player winner(List<Move> trick) {
    if (trick.length != 4) {
      throw ArgumentError('A trick must contain exactly four cards.');
    }

    final leadSuit = trick.first.card.suit;
    var winningMove = trick.first;
    for (final move in trick.skip(1)) {
      if (move.card.suit != leadSuit) {
        continue;
      }
      if (move.card.rank.index > winningMove.card.rank.index) {
        winningMove = move;
      }
    }
    return winningMove.player;
  }

  static Card winningCard(List<Move> trick) {
    final winnerPlayer = winner(trick);
    return trick.firstWhere((move) => move.player == winnerPlayer).card;
  }
}
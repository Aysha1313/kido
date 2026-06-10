import '../core/models/card.dart';
import '../core/models/game_state.dart';
import '../core/models/move.dart';
import '../core/models/player.dart';

class MoveGenerator {
  List<Move> generateLegalMoves(GameState state) {
    final player = state.currentPlayer;
    final cards = state.cardsFor(player);

    if (state.currentTrick.isEmpty) {
      return _orderedMoves(player, cards, maximizing: player.isNorthSouth);
    }

    final leadSuit = state.currentTrick.first.card.suit;
    final followSuitCards = cards.where((card) => card.suit == leadSuit).toList();
    final legalCards = followSuitCards.isNotEmpty ? followSuitCards : cards;
    return _orderedMoves(player, legalCards, maximizing: player.isNorthSouth);
  }

  List<Move> _orderedMoves(Player player, List<Card> cards, {required bool maximizing}) {
    final sortedCards = [...cards]..sort((left, right) {
        final rankComparison = left.rank.index.compareTo(right.rank.index);
        return maximizing ? rankComparison : -rankComparison;
      });

    return sortedCards.map((card) => Move(player: player, card: card)).toList(growable: false);
  }
}
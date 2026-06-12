import '../models/card.dart';
import '../models/game_state.dart';
import '../models/move.dart';

/// Generates all legal moves for the current player in the given state.
class MoveGenerator {
  /// Returns a list of legal [Move]s for [state.currentPlayer].
  static List<Move> legalMoves(GameState state) {
    final player = state.currentPlayer;
    final hand = state.hands[player]!;
    final leadSuit = state.currentTrick.leadSuit;

    List<CardModel> candidates;

    if (leadSuit == null) {
      // This player is the leader — any card is legal
      candidates = List<CardModel>.from(hand);
    } else {
      // Must follow suit if possible
      final followers = hand.where((c) => c.suit == leadSuit).toList();
      candidates = followers.isEmpty ? List<CardModel>.from(hand) : followers;
    }

    // Order moves: highest rank first (heuristic for better alpha-beta pruning)
    candidates.sort((a, b) => b.rank.compareTo(a.rank));

    return candidates.map((c) => Move(player, c)).toList();
  }
}

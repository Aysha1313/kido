import 'card.dart';

/// Represents a single play: one player plays one card.
class Move {
  final String player; // 'N', 'E', 'S', 'W'
  final CardModel card;

  const Move(this.player, this.card);

  @override
  String toString() => '$player:${card.shortLabel}';

  @override
  bool operator ==(Object other) =>
      other is Move && other.player == player && other.card == card;

  @override
  int get hashCode => player.hashCode ^ card.hashCode;
}

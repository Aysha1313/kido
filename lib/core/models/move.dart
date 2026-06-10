import 'card.dart';
import 'player.dart';

class Move {
  const Move({required this.player, required this.card});

  final Player player;
  final Card card;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'player': player.index,
        'card': card.index,
      };

  factory Move.fromMap(Map<String, dynamic> map) {
    return Move(
      player: Player.values[map['player'] as int],
      card: Card.fromIndex(map['card'] as int),
    );
  }

  Move copyWith({Player? player, Card? card}) {
    return Move(
      player: player ?? this.player,
      card: card ?? this.card,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Move && other.player == player && other.card == card;

  @override
  int get hashCode => Object.hash(player, card);

  @override
  String toString() => '${player.shortName}:${card.label}';
}
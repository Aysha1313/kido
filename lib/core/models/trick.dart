import 'card.dart';
import 'move.dart';
import 'player.dart';

class Trick {
  const Trick({required this.leader, this.plays = const []});

  final Player leader;
  final List<Move> plays;

  bool get isComplete => plays.length == 4;

  CardSuit? get leadSuit => plays.isEmpty ? null : plays.first.card.suit;

  Player get currentPlayer => leaderAtOffset(plays.length);

  Player leaderAtOffset(int offset) =>
      Player.values[(leader.index + offset) % Player.values.length];

  Trick play(Move move) => Trick(leader: leader, plays: [...plays, move]);
}
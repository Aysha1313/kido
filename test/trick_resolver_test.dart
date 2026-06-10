import 'package:flutter_test/flutter_test.dart';

import 'package:double_dummy_solver/core/models/card.dart';
import 'package:double_dummy_solver/core/models/move.dart';
import 'package:double_dummy_solver/core/models/player.dart';
import 'package:double_dummy_solver/solver/trick_resolver.dart';

void main() {
  test('Winner is the highest card in the lead suit', () {
    final trick = [
      Move(player: Player.north, card: Card(suit: CardSuit.hearts, rank: CardRank.two)),
      Move(player: Player.east, card: Card(suit: CardSuit.hearts, rank: CardRank.ace)),
      Move(player: Player.south, card: Card(suit: CardSuit.hearts, rank: CardRank.king)),
      Move(player: Player.west, card: Card(suit: CardSuit.spades, rank: CardRank.ace)),
    ];

    expect(TrickResolver.winner(trick), Player.east);
    expect(TrickResolver.winningCard(trick).label, 'AH');
  });
}
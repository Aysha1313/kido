import 'package:flutter_test/flutter_test.dart';

import 'package:double_dummy_solver/core/models/card.dart';
import 'package:double_dummy_solver/core/models/game_state.dart';
import 'package:double_dummy_solver/core/models/player.dart';
import 'package:double_dummy_solver/solver/alpha_beta_solver.dart';

int mask(Card card) => 1 << card.index;

void main() {
  test('Alpha-beta solver finds the forced NS trick in a one-trick position', () {
    final state = GameState.fromHands(
      hands: {
        Player.north: mask(const Card(suit: CardSuit.clubs, rank: CardRank.ace)),
        Player.east: mask(const Card(suit: CardSuit.diamonds, rank: CardRank.two)),
        Player.south: mask(const Card(suit: CardSuit.hearts, rank: CardRank.three)),
        Player.west: mask(const Card(suit: CardSuit.spades, rank: CardRank.four)),
      },
      leader: Player.north,
      targetTricks: 1,
    );

    final solver = AlphaBetaSolver();
    final result = solver.solve(state);

    expect(result.canForceTarget, isTrue);
    expect(result.maximumNorthSouthTricks, 1);
    expect(result.bestOpeningMove?.player, Player.north);
    expect(result.bestOpeningMove?.card.label, 'AC');
    expect(result.principalVariation, hasLength(4));
  });
}
import 'package:flutter_test/flutter_test.dart';

import 'package:double_dummy_solver/core/models/card.dart';

void main() {
  test('Card.fromIndex maps to the correct label', () {
    expect(Card.fromIndex(0).label, '2C');
    expect(Card.fromIndex(12).label, 'AC');
    expect(Card.fromIndex(51).label, 'AS');
  });

  test('Deck contains all 52 unique cards', () {
    final deck = Card.deck;
    expect(deck, hasLength(52));
    expect(deck.toSet(), hasLength(52));
  });
}
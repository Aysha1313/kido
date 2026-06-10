enum CardSuit { clubs, diamonds, hearts, spades }

extension CardSuitX on CardSuit {
  String get symbol => switch (this) {
        CardSuit.clubs => 'C',
        CardSuit.diamonds => 'D',
        CardSuit.hearts => 'H',
        CardSuit.spades => 'S',
      };

  String get displayName => switch (this) {
        CardSuit.clubs => 'Clubs',
        CardSuit.diamonds => 'Diamonds',
        CardSuit.hearts => 'Hearts',
        CardSuit.spades => 'Spades',
      };

  int get baseIndex => index * 13;
}

enum CardRank {
  two,
  three,
  four,
  five,
  six,
  seven,
  eight,
  nine,
  ten,
  jack,
  queen,
  king,
  ace,
}

extension CardRankX on CardRank {
  String get label => switch (this) {
        CardRank.two => '2',
        CardRank.three => '3',
        CardRank.four => '4',
        CardRank.five => '5',
        CardRank.six => '6',
        CardRank.seven => '7',
        CardRank.eight => '8',
        CardRank.nine => '9',
        CardRank.ten => '10',
        CardRank.jack => 'J',
        CardRank.queen => 'Q',
        CardRank.king => 'K',
        CardRank.ace => 'A',
      };

  int get trickValue => index;
}

class Card implements Comparable<Card> {
  const Card({required this.suit, required this.rank});

  final CardSuit suit;
  final CardRank rank;

  int get index => suit.index * 13 + rank.index;

  String get label => '${rank.label}${suit.symbol}';

  static Card fromIndex(int index) {
    final suit = CardSuit.values[index ~/ 13];
    final rank = CardRank.values[index % 13];
    return Card(suit: suit, rank: rank);
  }

  static List<Card> get deck => List<Card>.generate(52, Card.fromIndex);

  Map<String, dynamic> toMap() => <String, dynamic>{'index': index};

  factory Card.fromMap(Map<String, dynamic> map) => Card.fromIndex(map['index'] as int);

  @override
  int compareTo(Card other) {
    final suitComparison = suit.index.compareTo(other.suit.index);
    if (suitComparison != 0) {
      return suitComparison;
    }
    return rank.index.compareTo(other.rank.index);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Card && other.suit == suit && other.rank == rank;

  @override
  int get hashCode => Object.hash(suit, rank);

  @override
  String toString() => label;
}
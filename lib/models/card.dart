/// Represents a single playing card.
/// Suit: 'S' (Spades), 'H' (Hearts), 'D' (Diamonds), 'C' (Clubs)
/// Rank: 2–14 where 14 = Ace, 13 = King, 12 = Queen, 11 = Jack, 10 = Ten
class CardModel {
  final String suit;
  final int rank;

  const CardModel(this.suit, this.rank);

  // ── Display helpers ──────────────────────────────────────────────────────

  String get rankLabel {
    switch (rank) {
      case 14:
        return 'A';
      case 13:
        return 'K';
      case 12:
        return 'Q';
      case 11:
        return 'J';
      case 10:
        return 'T';
      default:
        return rank.toString();
    }
  }

  String get suitSymbol {
    switch (suit) {
      case 'S':
        return '♠';
      case 'H':
        return '♥';
      case 'D':
        return '♦';
      case 'C':
        return '♣';
      default:
        return suit;
    }
  }

  String get suitName {
    switch (suit) {
      case 'S':
        return 'Spades';
      case 'H':
        return 'Hearts';
      case 'D':
        return 'Diamonds';
      case 'C':
        return 'Clubs';
      default:
        return suit;
    }
  }

  String get rankName {
    switch (rank) {
      case 14:
        return 'Ace';
      case 13:
        return 'King';
      case 12:
        return 'Queen';
      case 11:
        return 'Jack';
      default:
        return rank.toString();
    }
  }

  /// Human-readable label e.g. "Ace of Spades", "7 of Hearts"
  String get fullName => '$rankName of $suitName';

  /// Short label e.g. "A♠", "7♥"
  String get shortLabel => '$rankLabel$suitSymbol';

  /// Unique string key for hashing / encoding
  String get key => '$suit$rank';

  // ── Equality ──────────────────────────────────────────────────────────────

  @override
  bool operator ==(Object other) =>
      other is CardModel && other.suit == suit && other.rank == rank;

  @override
  int get hashCode => suit.hashCode ^ rank.hashCode;

  @override
  String toString() => shortLabel;

  // ── Factory constructors ─────────────────────────────────────────────────

  /// Parse from short string like "AS", "KH", "TD", "2C"
  factory CardModel.fromShort(String s) {
    final rankChar = s[0].toUpperCase();
    final suitChar = s[s.length - 1].toUpperCase();
    int rank;
    switch (rankChar) {
      case 'A':
        rank = 14;
        break;
      case 'K':
        rank = 13;
        break;
      case 'Q':
        rank = 12;
        break;
      case 'J':
        rank = 11;
        break;
      case 'T':
        rank = 10;
        break;
      default:
        rank = int.parse(rankChar);
    }
    return CardModel(suitChar, rank);
  }

  Map<String, dynamic> toJson() => {
        'suit': suit,
        'rank': rank,
      };

  factory CardModel.fromJson(Map<String, dynamic> json) =>
      CardModel(json['suit'] as String, json['rank'] as int);

  CardModel copyWith({String? suit, int? rank}) =>
      CardModel(suit ?? this.suit, rank ?? this.rank);
}

/// All 52 cards in standard order, grouped by suit high→low
List<CardModel> get allCards {
  const suits = ['S', 'H', 'D', 'C'];
  final cards = <CardModel>[];
  for (final suit in suits) {
    for (int rank = 14; rank >= 2; rank--) {
      cards.add(CardModel(suit, rank));
    }
  }
  return cards;
}

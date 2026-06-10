import '../utils/bit_utils.dart';
import 'card.dart';
import 'move.dart';
import 'player.dart';

class GameState {
  const GameState({
    required this.northHand,
    required this.eastHand,
    required this.southHand,
    required this.westHand,
    required this.leader,
    required this.currentTrick,
    required this.nsTricks,
    required this.ewTricks,
    required this.targetTricks,
  });

  final int northHand;
  final int eastHand;
  final int southHand;
  final int westHand;
  final Player leader;
  final List<Move> currentTrick;
  final int nsTricks;
  final int ewTricks;
  final int targetTricks;

  factory GameState.empty({
    Player leader = Player.north,
    int targetTricks = 0,
  }) {
    return GameState(
      northHand: 0,
      eastHand: 0,
      southHand: 0,
      westHand: 0,
      leader: leader,
      currentTrick: const [],
      nsTricks: 0,
      ewTricks: 0,
      targetTricks: targetTricks,
    );
  }

  factory GameState.fromHands({
    required Map<Player, int> hands,
    required Player leader,
    int targetTricks = 0,
    int nsTricks = 0,
    int ewTricks = 0,
    List<Move> currentTrick = const [],
  }) {
    return GameState(
      northHand: hands[Player.north] ?? 0,
      eastHand: hands[Player.east] ?? 0,
      southHand: hands[Player.south] ?? 0,
      westHand: hands[Player.west] ?? 0,
      leader: leader,
      currentTrick: List<Move>.unmodifiable(currentTrick),
      nsTricks: nsTricks,
      ewTricks: ewTricks,
      targetTricks: targetTricks,
    );
  }

  factory GameState.fromMap(Map<String, dynamic> map) {
    final currentTrickMaps = (map['currentTrick'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    return GameState(
      northHand: map['northHand'] as int,
      eastHand: map['eastHand'] as int,
      southHand: map['southHand'] as int,
      westHand: map['westHand'] as int,
      leader: Player.values[map['leader'] as int],
      currentTrick: List<Move>.unmodifiable(
        currentTrickMaps.map(Move.fromMap),
      ),
      nsTricks: map['nsTricks'] as int,
      ewTricks: map['ewTricks'] as int,
      targetTricks: map['targetTricks'] as int,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'northHand': northHand,
        'eastHand': eastHand,
        'southHand': southHand,
        'westHand': westHand,
        'leader': leader.index,
        'currentTrick': currentTrick.map((move) => move.toMap()).toList(),
        'nsTricks': nsTricks,
        'ewTricks': ewTricks,
        'targetTricks': targetTricks,
      };

  GameState copyWith({
    int? northHand,
    int? eastHand,
    int? southHand,
    int? westHand,
    Player? leader,
    List<Move>? currentTrick,
    int? nsTricks,
    int? ewTricks,
    int? targetTricks,
  }) {
    return GameState(
      northHand: northHand ?? this.northHand,
      eastHand: eastHand ?? this.eastHand,
      southHand: southHand ?? this.southHand,
      westHand: westHand ?? this.westHand,
      leader: leader ?? this.leader,
      currentTrick: List<Move>.unmodifiable(currentTrick ?? this.currentTrick),
      nsTricks: nsTricks ?? this.nsTricks,
      ewTricks: ewTricks ?? this.ewTricks,
      targetTricks: targetTricks ?? this.targetTricks,
    );
  }

  Player get currentPlayer =>
      Player.values[(leader.index + currentTrick.length) % Player.values.length];

  int handMask(Player player) => switch (player) {
        Player.north => northHand,
        Player.east => eastHand,
        Player.south => southHand,
        Player.west => westHand,
      };

  int get cardsRemaining =>
      BitUtils.popCount(northHand) +
      BitUtils.popCount(eastHand) +
      BitUtils.popCount(southHand) +
      BitUtils.popCount(westHand);

  int get totalCardsPlayed =>
      nsTricks * 4 + ewTricks * 4 + currentTrick.length;

  int get completedTricks => nsTricks + ewTricks;

  bool get isTerminal => cardsRemaining == 0 && currentTrick.isEmpty;

  bool hasCard(Player player, Card card) =>
      BitUtils.contains(handMask(player), card.index);

  GameState playMove(Move move) {
    if (move.player != currentPlayer) {
      throw StateError(
        'It is ${currentPlayer.displayName}\'s turn, but ${move.player.displayName} attempted to play.',
      );
    }

    if (!hasCard(move.player, move.card)) {
      throw StateError('Player ${move.player.displayName} does not hold ${move.card.label}.');
    }

    final updatedTrick = [...currentTrick, move];
    final remainingMask = BitUtils.clearBit(handMask(move.player), move.card.index);

    final nextHands = switch (move.player) {
      Player.north => (remainingMask, eastHand, southHand, westHand),
      Player.east => (northHand, remainingMask, southHand, westHand),
      Player.south => (northHand, eastHand, remainingMask, westHand),
      Player.west => (northHand, eastHand, southHand, remainingMask),
    };

    if (updatedTrick.length < Player.values.length) {
      return GameState(
        northHand: nextHands.$1,
        eastHand: nextHands.$2,
        southHand: nextHands.$3,
        westHand: nextHands.$4,
        leader: leader,
        currentTrick: List<Move>.unmodifiable(updatedTrick),
        nsTricks: nsTricks,
        ewTricks: ewTricks,
        targetTricks: targetTricks,
      );
    }

    final winner = resolveTrickWinner(updatedTrick);
    return GameState(
      northHand: nextHands.$1,
      eastHand: nextHands.$2,
      southHand: nextHands.$3,
      westHand: nextHands.$4,
      leader: winner,
      currentTrick: const [],
      nsTricks: nsTricks + (winner.isNorthSouth ? 1 : 0),
      ewTricks: ewTricks + (winner.isNorthSouth ? 0 : 1),
      targetTricks: targetTricks,
    );
  }

  Player resolveTrickWinner(List<Move> trick) {
    final leadSuit = trick.first.card.suit;
    var winningMove = trick.first;
    for (final move in trick.skip(1)) {
      if (move.card.suit != leadSuit) {
        continue;
      }
      if (move.card.rank.index > winningMove.card.rank.index) {
        winningMove = move;
      }
    }
    return winningMove.player;
  }

  List<Card> cardsFor(Player player) {
    return BitUtils.indicesFromMask(handMask(player))
        .map(Card.fromIndex)
        .toList(growable: false);
  }

  int get remainingTrickCount =>
      (cardsRemaining + currentTrick.length) ~/ Player.values.length;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GameState &&
          other.northHand == northHand &&
          other.eastHand == eastHand &&
          other.southHand == southHand &&
          other.westHand == westHand &&
          other.leader == leader &&
          _sameTrick(other.currentTrick, currentTrick) &&
          other.nsTricks == nsTricks &&
          other.ewTricks == ewTricks &&
          other.targetTricks == targetTricks;

  @override
  int get hashCode => Object.hash(
        northHand,
        eastHand,
        southHand,
        westHand,
        leader,
        Object.hashAll(currentTrick),
        nsTricks,
        ewTricks,
        targetTricks,
      );

  static bool _sameTrick(List<Move> left, List<Move> right) {
    if (left.length != right.length) {
      return false;
    }
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) {
        return false;
      }
    }
    return true;
  }
}
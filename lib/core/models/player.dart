enum Player { north, east, south, west }

extension PlayerX on Player {
  Player get nextClockwise => Player.values[(index + 1) % Player.values.length];

  Player get previousCounterClockwise =>
      Player.values[(index + Player.values.length - 1) % Player.values.length];

  Player get partner => this == Player.north
      ? Player.south
      : this == Player.south
          ? Player.north
          : this == Player.east
              ? Player.west
              : Player.east;

  bool get isNorthSouth => this == Player.north || this == Player.south;

  String get displayName => switch (this) {
        Player.north => 'North',
        Player.east => 'East',
        Player.south => 'South',
        Player.west => 'West',
      };

  String get shortName => switch (this) {
        Player.north => 'N',
        Player.east => 'E',
        Player.south => 'S',
        Player.west => 'W',
      };
}
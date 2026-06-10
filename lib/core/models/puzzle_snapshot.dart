import 'game_state.dart';

class PuzzleSnapshot {
  const PuzzleSnapshot({
    required this.id,
    required this.name,
    required this.notes,
    required this.state,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String notes;
  final GameState state;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'name': name,
        'notes': notes,
        'state': state.toMap(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory PuzzleSnapshot.fromMap(Map<String, dynamic> map) {
    return PuzzleSnapshot(
      id: map['id'] as String,
      name: map['name'] as String,
      notes: map['notes'] as String,
      state: GameState.fromMap(map['state'] as Map<String, dynamic>),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}
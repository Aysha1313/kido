# ♠ Trick Solver — Double Dummy Puzzle Engine

A Flutter-based trick-taking puzzle game with a complete double-dummy solver.
Inspired by the card-play mechanics of Bridge.

---

## Project Structure

```
trick_solver/
├── lib/
│   ├── main.dart                          ← App entry point
│   ├── models/
│   │   ├── card.dart                      ← CardModel (suit + rank)
│   │   ├── move.dart                      ← Move (player + card)
│   │   ├── trick.dart                     ← Trick (plays, winner)
│   │   ├── game_state.dart                ← Immutable GameState
│   │   └── puzzle.dart                    ← Puzzle + PuzzleLibrary
│   ├── solver/
│   │   ├── move_generator.dart            ← Legal move generation
│   │   ├── trick_resolver.dart            ← Trick winner resolution
│   │   ├── transposition_table.dart       ← Memoization cache
│   │   ├── alpha_beta.dart                ← Alpha-Beta minimax engine
│   │   └── puzzle_validator.dart          ← canNorthSouthForce()
│   └── ui/
│       ├── theme/
│       │   └── app_theme.dart             ← Colors, typography, ThemeData
│       ├── screens/
│       │   ├── puzzle_list_screen.dart    ← Home — puzzle browser
│       │   ├── puzzle_detail_screen.dart  ← Board + solution tabs
│       │   └── custom_puzzle_builder_screen.dart ← Build your own
│       └── widgets/
│           ├── card_widget.dart           ← Card face/back rendering
│           ├── hand_widget.dart           ← Player hand display
│           ├── trick_area_widget.dart     ← 4-slot trick area (N/E/S/W)
│           ├── score_board_widget.dart    ← NS/EW trick count
│           └── solution_panel_widget.dart ← Optimal line display
├── test/
│   └── solver_test.dart                   ← Comprehensive unit tests
└── pubspec.yaml
```

---

## Algorithm

### Minimax with Alpha-Beta Pruning

```
NS  = Maximizing player (wants more tricks)
EW  = Minimizing player (wants fewer NS tricks)

solve(state, α, β):
  if terminal → return state.nsTricks
  if NS turn (maximizing):
    for each move:
      α = max(α, solve(child, α, β))
      if α ≥ β: break  // β cutoff
    return α
  else (minimizing):
    for each move:
      β = min(β, solve(child, α, β))
      if β ≤ α: break  // α cutoff
    return β
```

### Transposition Table

Every state is encoded as a canonical string key:

```
N:AS KS|E:2H 3H|S:AD CD|W:2D 3D|L:N|T:
```

Solved scores are cached in `Map<String, int>` to avoid recomputing
identical positions reached through different move orders.

### Move Ordering

Cards are sorted highest-rank first before expanding. This maximizes
alpha-beta pruning efficiency by exploring the strongest moves first.

### Legal Move Rules

| Condition          | Legal cards                     |
|--------------------|---------------------------------|
| Trick is empty     | Any card in hand                |
| Trick has lead suit | Cards matching lead suit only   |
| Void in lead suit  | Any card in hand                |

---

## Game Rules

- 4 players: North → East → South → West (clockwise)
- NS and EW are partnerships
- Leader plays any card; others must follow suit if possible
- Highest card of **lead suit** wins the trick
- Trick winner leads next trick
- Card ranking: A > K > Q > J > T > 9 > … > 2

---

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run on device/emulator
flutter run

# Run tests
flutter test
```

---

## Built-in Puzzles

| # | Title                          | Cards | Target |
|---|-------------------------------|-------|--------|
| 1 | Beginner: One Card             | 1     | 1      |
| 2 | Easy: Two Cards                | 2     | 2      |
| 3 | Medium: Suit Reading           | 2     | 1      |
| 4 | Hard: Four Cards — Squeeze     | 4     | 2      |
| 5 | Expert: Endplay                | 4     | 3      |
| 6 | Master: Communication Play     | 4     | 2      |

---

## Future Enhancements

- Trump suit support
- 13-card full hand solving (with PIMC optimization)
- Hint generation
- Puzzle generator engine
- Solution tree visualizer
- Cloud puzzle validation service
- Undo / step-through animation

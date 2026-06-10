# Double Dummy Solver

A Flutter puzzle game for trick-taking card problems with full-information double dummy analysis.

## Install Flutter

macOS setup:

1. Install Flutter from https://docs.flutter.dev/get-started/install/macos.
2. Unpack Flutter and add `flutter/bin` to your `PATH`.
3. Run `flutter doctor` and install the required Xcode, Android, and CocoaPods components.

## Run the app

```bash
flutter pub get
flutter run
```

## Architecture

- `lib/core`: card models, utilities, errors, and shared constants.
- `lib/solver`: move generation, trick resolution, hashing, and alpha-beta search.
- `lib/features`: Riverpod-backed UI screens for the home flow, editor, solver, and analysis views.
- `lib/services`: local Hive persistence.

## Notes

The solver uses immutable game states, legal move generation, trick resolution, alpha-beta pruning, and a transposition table.
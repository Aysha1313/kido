import 'dart:async';
import 'dart:isolate';

import '../models/card.dart';
import '../models/game_state.dart';
import '../models/move.dart';
import '../models/puzzle.dart';
import '../models/completed_trick.dart';
import 'move_generator.dart';
import 'dds_solver.dart';
import 'dds_bridge.dart';
import 'alpha_beta.dart' hide SolveResult;

// ─────────────────────────────────────────────────────────────────────────────
// PlayEngine — interactive game controller with correct Smart Play analysis
//
// Smart Play definition (per the user's specification):
//   A game is "Smart Play" if and only if EVERY card played by ALL 4 directions
//   was the optimal move according to double-dummy analysis.
//
// For each card played:
//   1. Before the move, call DDS.solve(state) with solutions=2 to get ALL
//      optimal cards for the current player.
//   2. Check if the card actually played is in that optimal set.
//      - NS optimal = achieves MAXIMUM NS tricks
//      - EW optimal = achieves MINIMUM NS tricks (= maximum EW tricks)
//   3. A card is "equivalent" (also optimal) if it achieves the same trick
//      count as the best card — multiple cards can all be optimal.
//
// The per-trick smart play check is:
//   All 4 moves in the trick were individually optimal per DDS.
//
// Final Smart Play badge = ALL tricks in the game were smart play tricks.
// ─────────────────────────────────────────────────────────────────────────────

typedef EngineListener = void Function();

/// Internal record of one card play, captured before the move is applied.
class _MoveRecord {
  final GameState stateBefore; // full state BEFORE this card was played
  final Move move;             // the card that was played

  const _MoveRecord(this.stateBefore, this.move);
}

class PlayEngine {
  // ── Configuration ──────────────────────────────────────────────────────────

  final Puzzle puzzle;

  // ── State ──────────────────────────────────────────────────────────────────

  late GameState _state;
  late GameState _stateBeforeTrick; // snapshot before current trick started

  final List<CompletedTrick> _trickHistory = [];

  /// Per-card move records accumulated for the current in-progress trick.
  final List<_MoveRecord> _currentTrickMoves = [];

  bool _isAnalysing = false;
  bool _isGameOver = false;

  // Cached per-game smart play result (set when game ends + all analysis done)
  bool? _gameSmartPlay;

  /// DDS-optimal NS trick count from the very first position (initial deal).
  /// Computed asynchronously when trick-0 analysis runs.
  /// Used as the definitive outcome check:
  ///   actual NS tricks ≠ initialOptimalNS → NOT Smart Play (someone blundered).
  int? _initialOptimalNS;

  /// The initial GameState (before any card is played), needed so we can run
  /// DDS on it independently even after the game ends.
  late GameState _initialState;

  int get nsTricks => _state.nsTricks;
  int get ewTricks => _state.ewTricks;
  GameState get state => _state;
  List<CompletedTrick> get trickHistory => List.unmodifiable(_trickHistory);
  bool get isAnalysing => _isAnalysing;
  bool get isGameOver => _isGameOver;
  bool get isTerminal => _state.isTerminal;

  /// Null while analysis is pending. True/false after game over + DDS done.
  bool? get gameSmartPlay => _gameSmartPlay;

  // ── Listeners ──────────────────────────────────────────────────────────────

  final List<EngineListener> _listeners = [];

  void addListener(EngineListener l) => _listeners.add(l);
  void removeListener(EngineListener l) => _listeners.remove(l);
  void _notify() {
    for (final l in _listeners) l();
  }

  // ── Constructor ────────────────────────────────────────────────────────────

  PlayEngine(this.puzzle) {
    _reset();
  }

  void _reset() {
    _state = GameState.initial(
      northHand: List<CardModel>.from(puzzle.northHand),
      eastHand: List<CardModel>.from(puzzle.eastHand),
      southHand: List<CardModel>.from(puzzle.southHand),
      westHand: List<CardModel>.from(puzzle.westHand),
      leader: puzzle.leader,
    );
    _initialState = _state;
    _stateBeforeTrick = _state;
    _trickHistory.clear();
    _currentTrickMoves.clear();
    _isAnalysing = false;
    _isGameOver = false;
    _gameSmartPlay = null;
    _initialOptimalNS = null;
  }

  void reset() {
    _reset();
    _notify();
  }

  // ── Legal moves ────────────────────────────────────────────────────────────

  List<Move> get legalMoves {
    if (_isGameOver || _state.isTerminal) return const [];
    return MoveGenerator.legalMoves(_state);
  }

  bool isLegal(String player, CardModel card) {
    if (player != _state.currentPlayer) return false;
    return legalMoves.any((m) => m.card == card);
  }

  // ── Play a card ────────────────────────────────────────────────────────────

  /// The user plays [card] for [player].
  /// Returns true if the move was accepted.
  bool playCard(String player, CardModel card) {
    if (_isGameOver || _state.isTerminal) return false;
    if (!isLegal(player, card)) return false;

    final move = Move(player, card);

    // Snapshot state BEFORE this card — needed for DDS analysis later.
    final stateBeforeCard = _state;

    // Snapshot before first card of trick.
    if (_state.currentTrick.plays.isEmpty) {
      _stateBeforeTrick = _state;
    }

    // Record this move with the state it was played from.
    _currentTrickMoves.add(_MoveRecord(stateBeforeCard, move));

    final stateBefore = _stateBeforeTrick;
    _state = _state.applyMove(move);

    // ── Trick complete? ──────────────────────────────────────────────────────
    if (_state.currentTrick.plays.isEmpty &&
        (_state.nsTricks + _state.ewTricks >
            stateBefore.nsTricks + stateBefore.ewTricks)) {
      // Capture the 4 move records for this trick before clearing them.
      final trickMoves = List<_MoveRecord>.from(_currentTrickMoves);
      _currentTrickMoves.clear();

      _recordCompletedTrick(stateBefore, _state, trickMoves);
    }

    if (_state.isTerminal) {
      _isGameOver = true;
    }

    _notify();
    return true;
  }

  // ── Record trick + run DDS analysis ───────────────────────────────────────

  void _recordCompletedTrick(
    GameState before,
    GameState after,
    List<_MoveRecord> trickMoveRecords,
  ) {
    final winner = after.leader;
    final wasNS = {'N', 'S'}.contains(winner);

    // Reconstruct the 4 moves in play order.
    final moves = trickMoveRecords.map((r) => r.move).toList();

    final trick = CompletedTrick(
      moves: moves,
      winner: winner,
      wasNSTrick: wasNS,
      nsTricksAfter: after.nsTricks,
      ewTricksAfter: after.ewTricks,
    );

    _trickHistory.add(trick);
    final trickIdx = _trickHistory.length - 1;

    // Run DDS asynchronously: analyse each of the 4 moves + the before/after.
    _runSmartPlayAnalysis(trickIdx, before, after, trickMoveRecords);
  }

  // ── Smart play analysis isolate ───────────────────────────────────────────

  /// Analyse [trickMoveRecords] using DDS to determine smart play.
  ///
  /// For each of the 4 cards played, we call DDS on the state BEFORE the card
  /// was played, get all optimal cards, and check if the actual card was among
  /// the optimal set.
  void _runSmartPlayAnalysis(
    int trickIdx,
    GameState before,
    GameState after,
    List<_MoveRecord> trickMoveRecords,
  ) async {
    _isAnalysing = true;
    _notify();

    try {
      // Solve the before/after positions for trick-level informational values.
      final optBefore = await _solveCountInIsolate(before);
      final optAfter = await _solveCountInIsolate(after);

      // ── OUTCOME CHECK (trick 0 only) ───────────────────────────────────────
      // `before` for trick 0 is the initial deal. DDS from that position gives
      // the true double-dummy optimal NS trick count.  We store it and later
      // compare with the actual result: if they differ, someone blundered.
      if (trickIdx == 0) {
        _initialOptimalNS = optBefore;
      }

      // For each card played, check if it was individually optimal.
      final moveOptimal = <bool>[];

      for (final record in trickMoveRecords) {
        final isOptimal = await _checkMoveOptimalInIsolate(
          record.stateBefore,
          record.move.card,
        );
        moveOptimal.add(isOptimal);
      }

      if (trickIdx < _trickHistory.length) {
        _trickHistory[trickIdx] = _trickHistory[trickIdx].withAnalysis(
          optimalNSBefore: optBefore,
          optimalNSAfter: optAfter,
          moveWasOptimal: moveOptimal,
        );
      }
    } catch (e) {
      // If DDS/alpha-beta fails, leave wasSmartPlay as null — shows spinner.
    }

    _isAnalysing = false;

    // After each trick's analysis completes, try to compute final smart play.
    // _computeGameSmartPlay guards itself: returns null until ALL tricks done.
    if (_isGameOver) {
      _computeGameSmartPlay();
    }

    _notify();
  }

  void _computeGameSmartPlay() {
    // ── Guard: wait until ALL tricks have completed their DDS analysis ──────
    if (_trickHistory.any((t) => t.wasSmartPlay == null)) {
      _gameSmartPlay = null;
      return;
    }

    // ── OUTCOME CHECK ────────────────────────────────────────────────────────
    // The double-dummy optimal NS trick count (from the initial position) must
    // equal the actual NS tricks won.  Any deviation means someone blundered:
    //   actualNS > optimalNS → EW made a mistake (let NS win too many)
    //   actualNS < optimalNS → NS made a mistake (missed available tricks)
    final optimalNS = _initialOptimalNS;
    if (optimalNS != null && _state.nsTricks != optimalNS) {
      _gameSmartPlay = false;
      return;
    }

    // ── PER-MOVE CHECK ───────────────────────────────────────────────────────
    // Every individual card played must have been the optimal choice.
    _gameSmartPlay = _trickHistory.every((t) => t.wasSmartPlay == true);
  }

  // ── Isolate helpers ───────────────────────────────────────────────────────

  /// Solve state → return optimal NS trick count.
  static Future<int> _solveCountInIsolate(GameState state) async {
    final port = ReceivePort();
    await Isolate.spawn(_countEntry, [port.sendPort, state]);
    final result = await port.first;
    if (result is Exception) throw result;
    return result as int;
  }

  static void _countEntry(List<dynamic> args) {
    final port = args[0] as SendPort;
    final state = args[1] as GameState;
    try {
      final solver = DdsSolver.instance;
      solver.init();
      port.send(solver.solveCount(state));
    } catch (e) {
      port.send(Exception(e.toString()));
    }
  }

  /// Check if [playedCard] was optimal in [stateBefore].
  ///
  /// "Optimal" = the played card achieves the same trick count as the
  /// best card for the current player:
  ///   NS optimal = achieves MAX NS tricks
  ///   EW optimal = achieves MIN NS tricks
  static Future<bool> _checkMoveOptimalInIsolate(
    GameState stateBefore,
    CardModel playedCard,
  ) async {
    final port = ReceivePort();
    await Isolate.spawn(_moveOptEntry, [port.sendPort, stateBefore, playedCard]);
    final result = await port.first;
    if (result is Exception) throw result;
    return result as bool;
  }

  static void _moveOptEntry(List<dynamic> args) {
    final port = args[0] as SendPort;
    final state = args[1] as GameState;
    final played = args[2] as CardModel;
    try {
      final solver = DdsSolver.instance;
      solver.init();

      if (solver.isDdsAvailable) {
        // ── DDS path: get all optimal cards with solutions=2 ────────────────
        final result = solver.solve(state);
        final optimalCount = result.nsTricks;

        for (final c in result.candidates) {
          if (c.nsTricks != optimalCount) continue;
          if (c.move.card.suit != played.suit) continue;

          // Direct rank match
          if (c.move.card.rank == played.rank) {
            port.send(true);
            return;
          }

          // Check DDS equals bitmask (equivalent lower-ranked cards)
          if (played.rank < c.move.card.rank &&
              ((c.equals >> played.rank) & 1) == 1) {
            port.send(true);
            return;
          }
        }
        port.send(false);
      } else {
        // ── Dart alpha-beta fallback ─────────────────────────────────────────
        // 1. Solve the position BEFORE the move → optimal NS trick count
        // 2. Apply the move → solve the resulting position
        // 3. The move is optimal if the result matches the optimal expectation:
        //    - NS player: the new optimal count should equal the before count
        //      (maximising — any card that doesn't reduce the max is optimal)
        //    - EW player: the new optimal count should equal the before count
        //      (minimising — any card that doesn't increase NS is optimal)
        //
        // More precisely: optimal count before accounts for both sides playing
        // perfectly. If the played card maintains that, it's optimal.

        final ab = AlphaBetaSolver();
        final optimalBefore = ab.solve(state).nsTricks;

        final afterState = state.applyMove(Move(state.currentPlayer, played));
        final ab2 = AlphaBetaSolver();
        final optimalAfter = ab2.solve(afterState).nsTricks;

        // A move is optimal if the resulting position's optimal count equals
        // what was expected BEFORE the move:
        //   - NS maximises: optimalAfter == optimalBefore  (didn't lose anything)
        //   - EW minimises: optimalAfter == optimalBefore  (didn't give anything away)
        //
        // Both sides: optimal if optimalAfter == optimalBefore.
        // (The trick resolution itself changes nsTricks, but optimalAfter already
        //  accounts for the completed trick score embedded in the state.)
        port.send(optimalAfter == optimalBefore);
      }
    } catch (e) {
      // If solver fails, conservatively mark as not optimal to avoid false Smart Play.
      port.send(false);
    }
  }


  // ── On-demand full solve (kept for internal use) ──────────────────────────

  Future<SolveResult> solveCurrentPosition() async {
    final port = ReceivePort();
    final state = _state;
    await Isolate.spawn(_fullSolveEntry, [port.sendPort, state]);
    final result = await port.first;
    if (result is Exception) throw result;
    return result as SolveResult;
  }

  static void _fullSolveEntry(List<dynamic> args) {
    final port = args[0] as SendPort;
    final state = args[1] as GameState;
    try {
      final solver = DdsSolver.instance;
      solver.init();
      port.send(solver.solve(state));
    } catch (e) {
      port.send(Exception(e.toString()));
    }
  }

  void dispose() {
    _listeners.clear();
  }
}

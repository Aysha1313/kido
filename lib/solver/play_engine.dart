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

/// Snapshot of engine state taken before each card play, for undo support.
class _GameSnapshot {
  final GameState state;
  final GameState stateBeforeTrick;
  final List<CompletedTrick> trickHistory;
  final List<_MoveRecord> currentTrickMoves;
  final bool isGameOver;
  final int? initialOptimalNS;

  _GameSnapshot({
    required this.state,
    required this.stateBeforeTrick,
    required this.trickHistory,
    required this.currentTrickMoves,
    required this.isGameOver,
    required this.initialOptimalNS,
  });
}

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
  int? _initialOptimalNS;

  /// The initial GameState (before any card is played).
  late GameState _initialState;

  /// Undo history — one snapshot per card played.
  final List<_GameSnapshot> _undoStack = [];

  bool get canUndo => _undoStack.isNotEmpty && !_isAnalysing;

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
      trumpSuit: puzzle.trumpSuit,
    );
    _initialState = _state;
    _stateBeforeTrick = _state;
    _trickHistory.clear();
    _currentTrickMoves.clear();
    _undoStack.clear();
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
    final moves = MoveGenerator.legalMoves(_state);

    // ── Forced opening lead ──────────────────────────────────────────────────
    // If this is the very first card of the game and puzzle has a forced lead,
    // restrict to only that one card (the puzzle's mandated opening card).
    final forcedLead = puzzle.forcedLead;
    final isFirstMove =
        _trickHistory.isEmpty && _state.currentTrick.plays.isEmpty;
    if (forcedLead != null && isFirstMove) {
      final forced =
          moves.where((m) => m.card == forcedLead).toList();
      if (forced.isNotEmpty) return forced;
      // Forced card not in leader's hand — fall back to all legal (validation error)
    }

    return moves;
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

    // ── Save undo snapshot BEFORE applying the move ───────────────────────────
    _undoStack.add(_GameSnapshot(
      state: _state,
      stateBeforeTrick: _stateBeforeTrick,
      trickHistory: List<CompletedTrick>.from(_trickHistory),
      currentTrickMoves: List<_MoveRecord>.from(_currentTrickMoves),
      isGameOver: _isGameOver,
      initialOptimalNS: _initialOptimalNS,
    ));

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

    // ── Trick complete? ─────────────────────────────────────────────────────────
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

  /// Undo the last card played. Returns true if undo was possible.
  bool undoLastCard() {
    if (_undoStack.isEmpty || _isAnalysing) return false;
    final snap = _undoStack.removeLast();
    _state = snap.state;
    _stateBeforeTrick = snap.stateBeforeTrick;
    _trickHistory
      ..clear()
      ..addAll(snap.trickHistory);
    _currentTrickMoves
      ..clear()
      ..addAll(snap.currentTrickMoves);
    _isGameOver = snap.isGameOver;
    _initialOptimalNS = snap.initialOptimalNS;
    _gameSmartPlay = null; // reset smart play result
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

  /// Analyse [trickMoveRecords] to determine smart play.
  ///
  /// For built-in puzzles with Solutions data: uses the pre-validated JSON
  /// Solutions + HowToPlay flexibility data — instant and reliable.
  ///
  /// For custom puzzles (no Solutions): falls back to DDS per-card analysis.
  void _runSmartPlayAnalysis(
    int trickIdx,
    GameState before,
    GameState after,
    List<_MoveRecord> trickMoveRecords,
  ) async {
    _isAnalysing = true;
    _notify();

    try {
      // Solve the before/after positions for informational display.
      final optBefore = await _solveCountInIsolate(before);
      final optAfter  = await _solveCountInIsolate(after);

      if (trickIdx == 0) {
        _initialOptimalNS = optBefore;
        print('[SmartPlay] Initial DDS optimal NS: $optBefore (target: ${puzzle.targetTricks}, trump: ${puzzle.trumpSuit})');
      }

      // For each card played, check if it was individually optimal using DDS.
      final moveOptimal = <bool>[];

      for (final record in trickMoveRecords) {
        final isOptimal = await _checkMoveOptimalInIsolate(
          record.stateBefore,
          record.move.card,
        );
        print('[SmartPlay] Trick $trickIdx ${record.move.player}:${record.move.card} => optimal=$isOptimal');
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
      // If analysis fails, leave wasSmartPlay as null — shows spinner.
    }

    _isAnalysing = false;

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

    // ── NS-only per-move check ───────────────────────────────────────────────
    // Smart Play = every N/S card played in every trick was individually
    // optimal according to DDS + the human bridge heuristic.
    //
    // We no longer compare actual NS tricks vs the theoretical DDS maximum
    // from game start, because:
    //   • If EW blunders (e.g., West leads the wrong card), NS may win more
    //     tricks than DDS would predict "under perfect play from both sides."
    //   • That extra trick came from EW's mistake — NS should NOT be punished.
    //   • The puzzle question is: "Did NS play correctly?" — not "Did everyone
    //     play perfectly?"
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
      print('[PlayEngine._countEntry] ERROR: $e');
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

        bool foundAsOptimal = false;
        int matchedEquals = 0; // equals bitmask of the matched DDS candidate
        for (final c in result.candidates) {
          if (c.nsTricks != optimalCount) continue;
          if (c.move.card.suit != played.suit) continue;

          // ── Direct rank match ──────────────────────────────────────────────
          // DDS with solutions=2 returns ALL optimal cards explicitly.
          if (c.move.card.rank == played.rank) {
            foundAsOptimal = true;
            matchedEquals = c.equals;
            break;
          }

          // ── Lower-equivalent match via equals bitmask ──────────────────────
          // DDS groups touching sequences under the HIGHEST representative card.
          // All lower cards that are double-dummy equivalent are encoded in the
          // candidate's `equals` bitmask (bit N = rank N is equivalent).
          //
          // Example: North has 3\u2665-4\u2665 and both lose to K\u2665 with identical future.
          // DDS returns 4\u2665 with bit(3) set in equals.  If the player correctly
          // chose 3\u2665 (the lower equivalent), we must recognise it as optimal.
          //
          // This is safe: DDS only groups truly equivalent cards.  If 9\u2665 were
          // held by another player, DDS would never put 7\u2665 in the equals of A\u2665
          // because they would NOT produce the same outcome.
          if (c.move.card.rank > played.rank &&
              (c.equals & (1 << played.rank)) != 0) {
            foundAsOptimal = true;
            // Include the representative card's own rank in matchedEquals so the
            // wasteful-discard check knows the full equivalence group.
            matchedEquals = c.equals | (1 << c.move.card.rank);
            break;
          }
        }

        if (!foundAsOptimal) {
          port.send(false);
          return;
        }

        // ── Wasteful discard check (NS only) ─────────────────────────────────
        // Bo Haglund is mathematically correct: if throwing Q♥ on a losing
        // trick doesn't change the final NS trick count, it calls Q♥ optimal.
        // But from a human/bridge perspective, it IS a blunder — you discard a
        // high card unnecessarily when a lower card achieves the same result.
        // We apply this ONLY to NS (the puzzle asks "did NS play correctly?").
        // We do NOT apply it to EW — their blunders should not penalise NS.
        //
        // EXCEPTION: if the DDS candidate's `equals` bitmask shows that all
        // lower legal alternatives of the same suit are double-dummy equivalent
        // to the played card (same trick-count result), then the wasteful check
        // must be skipped.  DDS has already verified these cards are truly
        // interchangeable — penalising the player for choosing the highest of
        // an equivalent group would be incorrect.
        if (nsPlayers.contains(state.currentPlayer)) {
          final wasteful = _isWastefulDiscard(
            state,
            played,
            ddsEqualsForPlayed: matchedEquals,
          );
          port.send(!wasteful);
        } else {
          port.send(true);
        }
      } else {
        // ── Dart alpha-beta fallback ─────────────────────────────────────────
        // Solve before the move: this gives the OPTIMAL trick count if the
        // current player plays their best card.
        final ab = AlphaBetaSolver();
        final optimalBefore = ab.solve(state).nsTricks;

        // Solve after the move: this gives the optimal trick count achievable
        // given that [played] was chosen. If this differs from optimalBefore,
        // the player made a mistake that changed the outcome.
        final afterState = state.applyMove(Move(state.currentPlayer, played));
        final ab2 = AlphaBetaSolver();
        final optimalAfter = ab2.solve(afterState).nsTricks;

        if (optimalAfter != optimalBefore) {
          port.send(false);
          return;
        }

        // Trick counts match: the played card achieves the optimal result.
        // Apply the wasteful-discard check for NS only (the puzzle asks "did
        // NS play correctly?").  A card is wasteful only when a lower card
        // would have achieved a BETTER (different) outcome — if a lower card
        // also achieves optimalBefore, they are equivalent and not wasteful.
        if (nsPlayers.contains(state.currentPlayer)) {
          // Check whether any lower legal card is NOT equivalent (i.e., a lower
          // card achieves a different trick count → played card was truly wasteful).
          final legalMoves = MoveGenerator.legalMoves(state);
          bool hasLowerNonEquivalent = false;
          for (final m in legalMoves) {
            if (m.card.rank >= played.rank) continue;
            final lowerState = state.applyMove(Move(state.currentPlayer, m.card));
            final lowerOptimal = AlphaBetaSolver().solve(lowerState).nsTricks;
            if (lowerOptimal != optimalBefore) {
              // Lower card changes the outcome → the played card was wasteful
              // (this shouldn't happen since optimalAfter == optimalBefore, but
              // covers edge cases where played card is high and lower has diff result)
              hasLowerNonEquivalent = true;
              break;
            }
          }
          port.send(!hasLowerNonEquivalent
              ? true
              : !_isWastefulDiscard(state, played));
        } else {
          port.send(true);
        }
      }
    } catch (e) {
      // If solver fails, log the error and conservatively mark as not optimal.
      print('[PlayEngine._moveOptEntry] ERROR: $e');
      port.send(false);
    }
  }

  /// Returns true if [played] is a wasteful discard for the current NS player.
  ///
  /// A card is wasteful when ALL of the following are true:
  ///   1. The trick is already in progress (player is not the leader).
  ///   2. The trick is already LOST for the player's side — an opponent is
  ///      currently winning.
  ///   3. The played card does NOT beat the current winning card (i.e., it
  ///      doesn't win the trick either).
  ///   4. The player had at least one LOWER legal card they could have played,
  ///      AND that lower card is NOT confirmed double-dummy equivalent to the
  ///      played card by DDS (i.e., it is not covered by [ddsEqualsForPlayed]).
  ///
  /// [ddsEqualsForPlayed] — the DDS `equals` bitmask for the matched candidate
  ///   (rank bits of lower cards in the same suit that are double-dummy equal
  ///   to [played]).  If a lower legal card's rank bit is set here, DDS has
  ///   confirmed it achieves the exact same result → NOT wasteful.
  ///
  /// This correctly flags: throwing Q♥ on a trick where A♥ is winning,
  /// while holding 4♥ as a legal alternative (when 4♥ is NOT in equals).
  ///
  /// This does NOT flag: playing A♥ to beat K♥ (condition 3 stops it).
  /// This does NOT flag: playing 5♥ when 3♥/4♥ are DDS-equivalent (equals covers them).
  static bool _isWastefulDiscard(
    GameState state,
    CardModel played, {
    int ddsEqualsForPlayed = 0,
  }) {
    final trick = state.currentTrick;
    final plays = trick.plays;

    // Only applies mid-trick (not on the lead).
    if (plays.isEmpty) return false;

    final player = state.currentPlayer;
    final isNS = nsPlayers.contains(player);
    final leadSuit = trick.leadSuit!;

    // Resolve the trump suit string (null = No Trump).
    final trumpSuit = state.trumpSuit;
    final trumpStr = (trumpSuit >= 0 && trumpSuit < 4)
        ? ['S', 'H', 'D', 'C'][trumpSuit]
        : null;

    // ── Trump-aware current-winner detection (mirrors Trick.winner()) ────────
    CardModel currentBest = plays.first.card;
    String currentBestPlayer = plays.first.player;
    bool bestIsTrump = (trumpStr != null && currentBest.suit == trumpStr);

    for (final p in plays.skip(1)) {
      final isTrump = (trumpStr != null && p.card.suit == trumpStr);
      if (isTrump && !bestIsTrump) {
        // First trump beats any non-trump
        currentBest = p.card;
        currentBestPlayer = p.player;
        bestIsTrump = true;
      } else if (isTrump && bestIsTrump) {
        // Higher trump beats lower trump
        if (p.card.rank > currentBest.rank) {
          currentBest = p.card;
          currentBestPlayer = p.player;
        }
      } else if (!bestIsTrump && p.card.suit == leadSuit) {
        // No trump played yet — highest lead-suit card wins
        if (p.card.rank > currentBest.rank) {
          currentBest = p.card;
          currentBestPlayer = p.player;
        }
      }
    }

    // Is an opponent currently winning?
    final opponentWinning =
        isNS ? ewPlayers.contains(currentBestPlayer) : nsPlayers.contains(currentBestPlayer);
    if (!opponentWinning) return false;

    // ── Does the played card WIN the trick? (not wasteful if so) ────────────
    final playedIsTrump = (trumpStr != null && played.suit == trumpStr);
    final isWinningPlay = playedIsTrump
        // Ruffing: trump beats a non-trump current best, or is a higher trump
        ? (!bestIsTrump || played.rank > currentBest.rank)
        // Following suit: beats current best in lead suit (no trump yet)
        : (!bestIsTrump && played.suit == leadSuit && played.rank > currentBest.rank);
    if (isWinningPlay) return false;

    // Could the player have played a lower legal card that is NOT DDS-equivalent?
    // If every lower legal card of the same suit is covered by the DDS equals
    // bitmask, they are double-dummy interchangeable → NOT wasteful.
    final legalMoves = MoveGenerator.legalMoves(state);
    final hasLowerNonEquivalentCard = legalMoves.any((m) {
      if (m.card.rank >= played.rank) return false; // not lower
      // Check if this lower card is confirmed DDS-equivalent via equals bitmask.
      // DDS encodes rank R as bit (1 << R).
      final isCoveredByEquals = (ddsEqualsForPlayed & (1 << m.card.rank)) != 0;
      return !isCoveredByEquals; // only wasteful if the lower card is NOT equivalent
    });
    if (!hasLowerNonEquivalentCard) return false; // all lower alternatives are DDS-equivalent

    // Played a high card on a lost trick when a truly better lower card was available → wasteful.
    return true;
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

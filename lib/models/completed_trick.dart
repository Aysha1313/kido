import 'move.dart';

// ─────────────────────────────────────────────────────────────────────────────
// CompletedTrick — immutable record of a finished trick.
// ─────────────────────────────────────────────────────────────────────────────

/// Records every detail of a completed trick, including DDS-derived analysis.
class CompletedTrick {
  /// The four moves in play order (leader first).
  final List<Move> moves;

  /// Player who won this trick.
  final String winner;

  /// True if the winner is North or South.
  final bool wasNSTrick;

  /// NS tricks total AFTER this trick was resolved.
  final int nsTricksAfter;

  /// EW tricks total AFTER this trick was resolved.
  final int ewTricksAfter;

  /// DDS-computed NS trick count achievable from the position BEFORE this
  /// trick started (i.e. what was on the table before anyone played).
  /// Null until computed asynchronously.
  final int? optimalNSBefore;

  /// DDS-computed NS trick count achievable from the position AFTER this
  /// trick completed.
  /// Null until computed asynchronously.
  final int? optimalNSAfter;

  /// Per-move smart play flags. One entry per card played in this trick.
  /// True = the move was optimal (matched DDS best), false = mistake.
  /// Null until DDS analysis completes.
  final List<bool?>? moveWasOptimal;

  /// Smart Play flag — true only when ALL 4 moves in this trick were optimal.
  ///
  /// Computed as:
  ///   optimalNSAfter == optimalNSBefore - (wasNSTrick ? 1 : 0)
  ///
  /// This is mathematically equivalent to "no tricks were lost vs double dummy"
  /// AND is validated by per-move DDS checks.
  ///
  /// Null while DDS analysis is still running.
  final bool? wasSmartPlay;

  const CompletedTrick({
    required this.moves,
    required this.winner,
    required this.wasNSTrick,
    required this.nsTricksAfter,
    required this.ewTricksAfter,
    this.optimalNSBefore,
    this.optimalNSAfter,
    this.moveWasOptimal,
    this.wasSmartPlay,
  });

  /// Return a copy with the DDS analysis filled in.
  ///
  /// [optimalNSBefore] — NS tricks achievable before this trick (informational).
  /// [optimalNSAfter]  — NS tricks achievable after this trick (informational).
  /// [moveWasOptimal]  — per-card optimality flags (4 entries).
  ///
  /// Smart Play = EVERY individual card in this trick was optimal per DDS.
  /// This is the only reliable check — it directly answers "was each move the
  /// best possible play for that player at that moment?"
  CompletedTrick withAnalysis({
    required int optimalNSBefore,
    required int optimalNSAfter,
    required List<bool> moveWasOptimal,
  }) {
    // Smart Play = every N or S card played was optimal.
    // We deliberately EXCLUDE E/W moves:
    //   • The puzzle asks "did NS play correctly?"
    //   • If EW blunders (e.g., West leads the wrong card), that should NOT
    //     penalise NS — NS can't control what opponents do.
    //   • EW optimality is still captured in moveWasOptimal for display,
    //     but does not affect the trick's smart-play flag.
    final nsMoveIndices = <int>[];
    for (int i = 0; i < moves.length && i < moveWasOptimal.length; i++) {
      if (moves[i].player == 'N' || moves[i].player == 'S') {
        nsMoveIndices.add(i);
      }
    }

    final bool smart;
    if (nsMoveIndices.isEmpty) {
      smart = true; // no NS moves to judge (shouldn't happen in practice)
    } else {
      smart = nsMoveIndices.every((i) => moveWasOptimal[i]);
    }

    return CompletedTrick(
      moves: moves,
      winner: winner,
      wasNSTrick: wasNSTrick,
      nsTricksAfter: nsTricksAfter,
      ewTricksAfter: ewTricksAfter,
      optimalNSBefore: optimalNSBefore,
      optimalNSAfter: optimalNSAfter,
      moveWasOptimal: moveWasOptimal,
      wasSmartPlay: smart,
    );
  }

  @override
  String toString() =>
      'Trick(winner: $winner, NS: $nsTricksAfter, smartPlay: $wasSmartPlay)';
}

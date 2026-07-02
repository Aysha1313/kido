import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;

import '../models/card.dart';
import '../models/game_state.dart';
import '../models/move.dart';
import 'dds_ffi.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DdsBridge — high-level Dart wrapper over Bo Haglund's DDS SolveBoard()
//
// Handles:
//   • DLL loading from multiple candidate paths
//   • GameState → deal struct conversion
//   • futureTricks → DdsSolveResult parsing
//   • Thread-safe single-threaded call (threadIndex = 0)
// ─────────────────────────────────────────────────────────────────────────────

/// Result returned by the DDS engine for a position.
class DdsSolveResult {
  /// Best achievable NS tricks under optimal play from both sides.
  final int nsTricks;

  /// Best opening move for the current player.
  final Move? bestMove;

  /// All candidate moves with their optimal trick counts (for current player).
  final List<DdsCandidate> candidates;

  /// Nodes searched internally by DDS.
  final int nodes;

  const DdsSolveResult({
    required this.nsTricks,
    this.bestMove,
    required this.candidates,
    required this.nodes,
  });

  @override
  String toString() =>
      'DdsSolveResult(nsTricks: $nsTricks, bestMove: $bestMove, '
      'candidates: ${candidates.length}, nodes: $nodes)';
}

/// A single candidate card with its associated double-dummy trick score.
class DdsCandidate {
  final Move move;

  /// Number of NS tricks achievable if this card is played, under optimal play.
  final int nsTricks;

  /// Equal-ranked cards encoded as holding bitmask (lower ranks that tie).
  final int equals;

  const DdsCandidate({
    required this.move,
    required this.nsTricks,
    required this.equals,
  });

  @override
  String toString() => '${move.player}:${move.card} → $nsTricks tricks';
}

/// Exception thrown when the DDS library cannot be found or a call fails.
class DdsException implements Exception {
  final String message;
  const DdsException(this.message);

  @override
  String toString() => 'DdsException: $message';
}

// ─────────────────────────────────────────────────────────────────────────────

class DdsBridge {
  static DdsBridge? _instance;

  late final DynamicLibrary _lib;
  late final SolveBoardDart _solveBoard;
  late final SetMaxThreadsDart _setMaxThreads;
  late final FreeMemoryDart _freeMemory;

  bool _initialised = false;

  /// Singleton — call once at startup.
  static DdsBridge get instance {
    _instance ??= DdsBridge._();
    return _instance!;
  }

  DdsBridge._();

  // ── Initialisation ──────────────────────────────────────────────────────────

  /// Load the DDS DLL.  Tries several candidate paths.
  /// Throws [DdsException] if the library cannot be found.
  void init() {
    if (_initialised) return;

    final dllPath = _findDll();
    try {
      _lib = DynamicLibrary.open(dllPath);
    } catch (e) {
      throw DdsException('Failed to open DDS library at "$dllPath": $e');
    }

    _solveBoard = _lib
        .lookupFunction<SolveBoardC, SolveBoardDart>('SolveBoard');

    _setMaxThreads = _lib
        .lookupFunction<SetMaxThreadsC, SetMaxThreadsDart>('SetMaxThreads');

    _freeMemory = _lib
        .lookupFunction<FreeMemoryC, FreeMemoryDart>('FreeMemory');

    // Use single thread — avoids complexity on first run
    _setMaxThreads(1);

    _initialised = true;
  }

  bool get isInitialised => _initialised;

  /// Release DDS memory.
  void dispose() {
    if (_initialised) {
      _freeMemory();
      _initialised = false;
    }
  }

  // ── Core solve ──────────────────────────────────────────────────────────────

  /// Solve [state] and return the best NS trick count + all candidate moves.
  ///
  /// Uses SolveBoard with:
  ///   target    = -1  (find maximum tricks)
  ///   solutions =  2  (return all optimal cards)
  ///   mode      =  1  (always search)
  ///   thread    =  0
  DdsSolveResult solve(GameState state) {
    if (!_initialised) init();

    // Allocate native structs on the C heap
    final dealPtr = calloc<Deal>();
    final futPtr = calloc<FutureTricks>();

    try {
      _fillDeal(dealPtr.ref, state);

      final ret = _solveBoard(
        dealPtr.ref,
        -1,   // target: find max tricks
        2,    // solutions: return all optimum cards
        1,    // mode: always search
        futPtr,
        0,    // threadIndex
      );

      if (ret != ddsReturnNoFault) {
        throw DdsException(
          'SolveBoard returned error: ${ddsErrorString(ret)} ($ret)',
        );
      }

      return _parseResult(futPtr.ref, state);
    } finally {
      calloc.free(dealPtr);
      calloc.free(futPtr);
    }
  }

  /// Quick solve returning only the single best trick count (fastest).
  ///
  /// Uses solutions=1 so only one card is returned.
  int solveCount(GameState state) {
    if (!_initialised) init();

    final dealPtr = calloc<Deal>();
    final futPtr = calloc<FutureTricks>();

    try {
      _fillDeal(dealPtr.ref, state);

      final ret = _solveBoard(
        dealPtr.ref,
        -1,
        1,    // one card only
        1,
        futPtr,
        0,
      );

      if (ret != ddsReturnNoFault) {
        throw DdsException(
          'SolveBoard (count) returned error: ${ddsErrorString(ret)} ($ret)',
        );
      }

      // score[0] is the max achievable NS tricks when target=-1, solutions=1
      final score = futPtr.ref.score[0];
      // NS is always the maximising side; score is from leader's side perspective.
      // When NS leads: score is NS tricks.
      // When EW leads: score is EW tricks → convert.
      final currentPlayer = state.currentPlayer;
      final isNSPlayer = {'N', 'S'}.contains(currentPlayer);
      if (isNSPlayer) {
        return score;
      } else {
        // EW is maximising from their view — score = EW tricks
        // NS tricks = totalRemaining - EW tricks? No —
        // DDS always reports from the POV of the "side to play" when target=-1.
        // Actually per DDS docs: score is "number of tricks the side to play can make"
        // which for EW means EW tricks.  Convert to NS.
        final totalCards = state.hands.values
              .fold<int>(0, (s, h) => s + h.length) +
              state.currentTrick.plays.length;
          final remainingTricks = (totalCards / 4).ceil();
          final alreadyNS = state.nsTricks;
          // DDS score = tricks EW can still win; so NS remaining = remainingTricks - score
          return alreadyNS + (remainingTricks - score);
      }
    } finally {
      calloc.free(dealPtr);
      calloc.free(futPtr);
    }
  }

  // ── Deal construction ───────────────────────────────────────────────────────

  /// Fill a [Deal] struct from our [GameState].
  void _fillDeal(Deal deal, GameState state) {
    // Trump suit (NT = 4 for no trump)
    deal.trump = 4; // No trump for now; extend later for trump support

    // Leader of current trick
    deal.first = playerToDds(state.leader);

    // Cards already played to the current trick (up to 3)
    final plays = state.currentTrick.plays;
    for (int i = 0; i < 3; i++) {
      if (i < plays.length) {
        deal.currentTrickSuit[i] = suitToDds(plays[i].card.suit);
        deal.currentTrickRank[i] = plays[i].card.rank;
      } else {
        deal.currentTrickSuit[i] = 0;
        deal.currentTrickRank[i] = 0;
      }
    }

    // Remaining cards — remainCards[hand][suit] as bitmask
    // Our 4×4 is flattened to 16 Uint32 in row-major order:
    //   index = hand*4 + suit
    const handOrder = ['N', 'E', 'S', 'W'];
    const suitOrder = ['S', 'H', 'D', 'C']; // S=0, H=1, D=2, C=3

    for (int h = 0; h < 4; h++) {
      final player = handOrder[h];
      final hand = state.hands[player] ?? [];
      for (int s = 0; s < 4; s++) {
        final suit = suitOrder[s];
        int bitmask = 0;
        for (final card in hand) {
          if (card.suit == suit) {
            bitmask |= rankToBit(card.rank);
          }
        }
        deal.remainCards[h * 4 + s] = bitmask;
      }
    }
  }

  // ── Result parsing ──────────────────────────────────────────────────────────

  DdsSolveResult _parseResult(FutureTricks fut, GameState state) {
    final player = state.currentPlayer;
    final isNSPlayer = {'N', 'S'}.contains(player);

    final candidates = <DdsCandidate>[];
    int bestNSTricks = isNSPlayer ? -1 : 999;

    final count = fut.cards.clamp(0, 13);

    for (int i = 0; i < count; i++) {
      final suitInt = fut.suit[i];
      final rankInt = fut.rank[i];
      final rawScore = fut.score[i];

      if (suitInt < 0 || suitInt > 3 || rankInt < 2 || rankInt > 14) continue;

      final suit = ddsSuitToStr(suitInt);
      final card = CardModel(suit, rankInt);
      final move = Move(player, card);

      // Convert DDS score to NS tricks
      // DDS scores from the "side to play" perspective:
      //   if NS plays → score = NS tricks achievable
      //   if EW plays → score = EW tricks achievable → NS = remaining - score
      int nsTricks;
      if (rawScore < 0) {
        // -1 = target not reached (shouldn't happen with target=-1)
        // -2 = single card, score not computed
        nsTricks = isNSPlayer ? state.nsTricks : state.nsTricks;
      } else {
        if (isNSPlayer) {
          nsTricks = state.nsTricks + rawScore;
        } else {
          // rawScore = EW tricks still to win
          final totalCards = state.hands.values
              .fold<int>(0, (s, h) => s + h.length) +
              state.currentTrick.plays.length;
          final remainingTricks = (totalCards / 4).ceil();
          nsTricks = state.nsTricks + (remainingTricks - rawScore);
        }
      }

      candidates.add(DdsCandidate(
        move: move,
        nsTricks: nsTricks,
        equals: fut.equals[i],
      ));

      // Track best: NS wants max, EW (minimising) will play to minimise NS
      if (isNSPlayer) {
        if (nsTricks > bestNSTricks) bestNSTricks = nsTricks;
      } else {
        if (nsTricks < bestNSTricks) bestNSTricks = nsTricks;
      }
    }

    // Best move = first candidate achieving bestNSTricks
    Move? bestMove;
    if (candidates.isNotEmpty) {
      final best = candidates.firstWhere(
        (c) => c.nsTricks == bestNSTricks,
        orElse: () => candidates.first,
      );
      bestMove = best.move;
      bestNSTricks = best.nsTricks;
    }

    return DdsSolveResult(
      nsTricks: bestNSTricks < 0 ? state.nsTricks : bestNSTricks,
      bestMove: bestMove,
      candidates: candidates,
      nodes: fut.nodes,
    );
  }

  // ── DLL path resolution ─────────────────────────────────────────────────────

  String _findDll() {
    final candidates = _dllCandidates();
    for (final path in candidates) {
      if (!File(path).existsSync()) continue;
      // Verify the file can actually be loaded (guards against wrong-arch DLLs,
      // e.g. a stale 32-bit dds.dll copied into the 64-bit build directory).
      try {
        DynamicLibrary.open(path);
        return path; // Opens successfully — use this one.
      } catch (_) {
        // Wrong architecture or corrupt file — try the next candidate.
        continue;
      }
    }
    throw DdsException(
      'Could not find a loadable dds.dll in any of the following paths:\n'
      '${candidates.join("\n")}\n\n'
      'Please download the 64-bit dds.dll from:\n'
      'https://github.com/dds-bridge/dds/releases\n'
      'and place it at: ${candidates.first}',
    );
  }

  List<String> _dllCandidates() {
    final exe = File(Platform.resolvedExecutable);
    final exeDir = exe.parent.path;
    final projectRoot = _findProjectRoot();

    return [
      // Windows release build — same directory as the .exe
      p.join(exeDir, 'dds.dll'),
      // Windows debug / flutter run
      p.join(exeDir, 'data', 'flutter_assets', 'dds.dll'),
      // Project root (for development convenience)
      p.join(projectRoot, 'dds.dll'),
      // windows/runner folder
      p.join(projectRoot, 'windows', 'runner', 'dds.dll'),
      // build output
      p.join(projectRoot, 'build', 'windows', 'runner', 'Release', 'dds.dll'),
      p.join(projectRoot, 'build', 'windows', 'runner', 'Debug', 'dds.dll'),
    ];
  }

  /// Walk up from the executable's directory to find pubspec.yaml
  String _findProjectRoot() {
    var dir = Directory(File(Platform.resolvedExecutable).parent.path);
    for (int i = 0; i < 8; i++) {
      if (File(p.join(dir.path, 'pubspec.yaml')).existsSync()) {
        return dir.path;
      }
      final parent = dir.parent;
      if (parent.path == dir.path) break;
      dir = parent;
    }
    return Directory.current.path;
  }
}

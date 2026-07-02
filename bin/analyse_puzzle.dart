// bin/analyse_puzzle.dart
// Diagnostic: Trace Bo Haglund's exact output for each move in the reported puzzle.
//
// Position:
//   N: 3H, JH, 2H   (ranks 3, 11, 2)
//   E: AH, 7H, 6H   (ranks 14,  7, 6)
//   S: QH, 9H, 4H   (ranks 12,  9, 4)
//   W: KH, 10H, 8H  (ranks 13, 10, 8)
//   Leader: N,  Target: NS win 1 trick
//
// Reported play sequence:
//   Trick 1: N=3H, E=AH, S=QH, W=KH  → East wins
//   Trick 2: E=7H, S=9H, W=10H, N=JH → North wins
//   Trick 3: N=2H, E=6H, S=4H, W=8H  → West wins
//
// App shows: Smart Play ✓  (NS got 1 trick = target)
// User says: NOT smart play (QH thrown on a losing trick)
//
// This script calls DDS from each of the 12 pre-move positions
// and prints what it considers "optimal".

import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;

// ── FFI structs (inline — no imports needed) ──────────────────────────────────

final class Deal extends Struct {
  @Int32() external int trump;
  @Int32() external int first;
  @Array(3) external Array<Int32> currentTrickSuit;
  @Array(3) external Array<Int32> currentTrickRank;
  @Array(16) external Array<Uint32> remainCards;
}

final class FutureTricks extends Struct {
  @Int32() external int nodes;
  @Int32() external int cards;
  @Array(13) external Array<Int32> suit;
  @Array(13) external Array<Int32> rank;
  @Array(13) external Array<Int32> equals;
  @Array(13) external Array<Int32> score;
}

typedef SolveBoardC = Int32 Function(Deal, Int32, Int32, Int32, Pointer<FutureTricks>, Int32);
typedef SolveBoardDart = int Function(Deal, int, int, int, Pointer<FutureTricks>, int);
typedef SetMaxThreadsC = Int32 Function(Int32);
typedef SetMaxThreadsDart = int Function(int);

// ── Helpers ───────────────────────────────────────────────────────────────────

int suitIdx(String s) => {'S':0,'H':1,'D':2,'C':3}[s]!;
int handIdx(String p) => {'N':0,'E':1,'S':2,'W':3}[p]!;
int rankBit(int r) => 1 << r;
String suitSym(int s) => ['♠','♥','♦','♣'][s];
String rankLabel(int r) {
  if (r == 14) return 'A';
  if (r == 13) return 'K';
  if (r == 12) return 'Q';
  if (r == 11) return 'J';
  if (r == 10) return 'T';
  return r.toString();
}

// ── Hand representation ───────────────────────────────────────────────────────

// Map<player, Map<suit, Set<rank>>>
typedef HandMap = Map<String, Map<String, Set<int>>>;

HandMap initialHands() => {
  'N': {'H': {3, 11, 2}},
  'E': {'H': {14, 7, 6}},
  'S': {'H': {12, 9, 4}},
  'W': {'H': {13, 10, 8}},
};

HandMap cloneHands(HandMap h) {
  return {
    for (final e in h.entries)
      e.key: {for (final s in e.value.entries) s.key: Set<int>.from(s.value)}
  };
}

void removeCard(HandMap h, String player, String suit, int rank) {
  h[player]![suit]!.remove(rank);
}

void fillDeal(Deal deal, HandMap hands, int firstHand,
    List<(String, int)> currentTrickPlays) {
  deal.trump = 4; // NT
  deal.first = firstHand;

  for (int i = 0; i < 3; i++) {
    if (i < currentTrickPlays.length) {
      final (suit, rank) = currentTrickPlays[i];
      deal.currentTrickSuit[i] = suitIdx(suit);
      deal.currentTrickRank[i] = rank;
    } else {
      deal.currentTrickSuit[i] = 0;
      deal.currentTrickRank[i] = 0;
    }
  }

  final playerOrder = ['N','E','S','W'];
  final suitOrder = ['S','H','D','C'];
  for (int h = 0; h < 4; h++) {
    final pl = playerOrder[h];
    for (int s = 0; s < 4; s++) {
      final su = suitOrder[s];
      int bitmask = 0;
      for (final r in (hands[pl]![su] ?? {})) {
        bitmask |= rankBit(r);
      }
      deal.remainCards[h * 4 + s] = bitmask;
    }
  }
}

// ── Main ──────────────────────────────────────────────────────────────────────

void main() {
  // Load DLL
  final dll = _findDll();
  print('Loading DDS from: $dll\n');
  final lib = DynamicLibrary.open(dll);
  final solveBoard = lib.lookupFunction<SolveBoardC, SolveBoardDart>('SolveBoard');
  final setMaxThreads = lib.lookupFunction<SetMaxThreadsC, SetMaxThreadsDart>('SetMaxThreads');
  setMaxThreads(1);

  // ── Simulate the play and probe DDS at each step ─────────────────────────

  // Play sequence: (leader, [N-play, E-play, S-play, W-play])
  // Trick 1: N leads 3H, E plays AH, S plays QH, W plays KH
  // Trick 2: E leads 7H, S plays 9H, W plays 10H, N plays JH
  // Trick 3: N leads 2H, E plays 6H, S plays 4H, W plays 8H

  final plays = [
    // (player, suit, rank)
    ('N','H',3), ('E','H',14), ('S','H',12), ('W','H',13),  // Trick 1
    ('E','H',7), ('S','H',9),  ('W','H',10), ('N','H',11),  // Trick 2
    ('N','H',2), ('E','H',6),  ('S','H',4),  ('W','H',8),   // Trick 3
  ];

  HandMap hands = initialHands();
  int nsWon = 0;
  int ewWon = 0;

  // currentTrick state
  String trickLeader = 'N';
  List<(String,int)> trickPlays = []; // suit,rank of cards played so far this trick
  final playerOrder = ['N','E','S','W'];

  int playIdx = 0;

  for (int trick = 0; trick < 3; trick++) {
    print('═' * 60);
    print('TRICK ${trick+1}  (Leader: $trickLeader)');
    print('─' * 60);

    trickPlays = [];
    final trickStart = playIdx;
    final leaderIdx = handIdx(trickLeader);
    String highSuit = 'H';
    int highRank = -1;
    String highPlayer = '';

    for (int card = 0; card < 4; card++) {
      final (pl, su, rk) = plays[playIdx];

      // Probe DDS BEFORE this play
      final dealPtr = calloc<Deal>();
      final futPtr = calloc<FutureTricks>();
      fillDeal(dealPtr.ref, hands,
          (handIdx(trickLeader)),
          trickPlays);

      final ret = solveBoard(dealPtr.ref, -1, 2, 1, futPtr, 0);

      final isNSPlayer = pl == 'N' || pl == 'S';
      final optimalCount = futPtr.ref.score[0]; // best for side-to-play

      // Gather all candidates at the optimal trick count
      final numCands = futPtr.ref.cards.clamp(0, 13);
      final allCands = <String>[];
      final optimalCards = <int>{}; // ranks of cards that achieve optimal

      // DDS scores from leader's side perspective when target=-1
      // For NS player: score = NS tricks side can still win
      // For EW player: score = EW tricks side can still win

      final remaining = hands.values.fold(0, (s, m) => s + m.values.fold(0, (a,b) => a + b.length))
          + trickPlays.length;
      final remainingTricks = (remaining / 4).ceil();

      int bestNSScore = -999;
      for (int i = 0; i < numCands; i++) {
        final cSuit = futPtr.ref.suit[i];
        final cRank = futPtr.ref.rank[i];
        final cScore = futPtr.ref.score[i];
        if (cRank < 2 || cRank > 14) continue;

        int nsTricks;
        if (isNSPlayer) {
          nsTricks = nsWon + cScore;
        } else {
          nsTricks = nsWon + (remainingTricks - cScore);
        }

        if (nsTricks > bestNSScore) bestNSScore = nsTricks;

        allCands.add('${rankLabel(cRank)}${suitSym(cSuit)} → ${nsTricks} NS tricks');
      }

      // Check if played card is optimal
      bool isOptimal = false;
      for (int i = 0; i < numCands; i++) {
        final cSuit = futPtr.ref.suit[i];
        final cRank = futPtr.ref.rank[i];
        final cScore = futPtr.ref.score[i];
        if (cRank < 2 || cRank > 14) continue;
        if (cSuit != suitIdx(su)) continue;

        int nsTricks;
        if (isNSPlayer) {
          nsTricks = nsWon + cScore;
        } else {
          nsTricks = nsWon + (remainingTricks - cScore);
        }

        if (nsTricks != bestNSScore) continue;

        // Direct rank match
        if (cRank == rk) { isOptimal = true; break; }
        // Equals bitmask
        if (rk < cRank && ((futPtr.ref.equals[i] >> rk) & 1) == 1) { isOptimal = true; break; }
      }

      calloc.free(dealPtr);
      calloc.free(futPtr);

      final playerLabel = '$pl (${isNSPlayer ? "NS" : "EW"})';
      print('\n  $playerLabel plays ${rankLabel(rk)}${suitSym(suitIdx(su))}');
      print('  DDS candidates (all equivalent suits returned):');
      for (final c in allCands) { print('    $c'); }
      print('  Best NS outcome from this position: $bestNSScore');
      print('  Is played card optimal per DDS? ${isOptimal ? "✅ YES" : "❌ NO"}');

      // Update trick state
      trickPlays.add((su, rk));
      removeCard(hands, pl, su, rk);

      // Track trick winner
      if (highRank == -1 || (su == highSuit && rk > highRank)) {
        highRank = rk;
        highPlayer = pl;
      }

      playIdx++;
    }

    final trickWonByNS = highPlayer == 'N' || highPlayer == 'S';
    if (trickWonByNS) nsWon++; else ewWon++;
    trickLeader = highPlayer;
    print('\n  → Trick won by: $highPlayer (${trickWonByNS ? "NS" : "EW"})  | NS:$nsWon EW:$ewWon');
  }

  print('\n${'═' * 60}');
  print('FINAL: NS=$nsWon tricks, EW=$ewWon tricks, Target=1');
  print('${'═' * 60}\n');
}

String _findDll() {
  final candidates = [
    p.join(Directory.current.path, 'dds.dll'),
    r'd:\gaming\trick_solver\dds.dll',
  ];
  for (final c in candidates) {
    if (File(c).existsSync()) return c;
  }
  throw Exception('dds.dll not found. Candidates: $candidates');
}

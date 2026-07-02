// bin/analyse_ew_midtrick.dart
//
// Diagnoses the EXACT scenario the user describes:
//   After trick 1 (West wins with 10H, East saved AH):
//     N: JH, 2H
//     E: AH, 7H   ← East STILL HAS AH
//     S: QH, 9H
//     W: KH, 8H
//
//   Trick 2 (West leads): W=8H, N=2H played, East to play
//   Q: Does DDS say 7H and AH are both optimal, or does it catch the difference?
//
// Expected human logic:
//   If East plays 7H → South's 9H beats West's 8H → NS wins trick!
//   If East plays AH → AH is highest card → EW wins trick, NS gets 0 tricks.
//
// This script calls DDS directly on the mid-trick state to see what it returns.

import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;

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

int rankBit(int r) => 1 << r;
String rankLabel(int r) {
  if (r == 14) return 'A';
  if (r == 13) return 'K';
  if (r == 12) return 'Q';
  if (r == 11) return 'J';
  if (r == 10) return 'T';
  return r.toString();
}
String suitSym(int s) => ['♠','♥','♦','♣'][s];

void main() {
  final dll = p.join(Directory.current.path, 'dds.dll');
  print('Loading DDS: $dll\n');
  final lib = DynamicLibrary.open(dll);
  final sb = lib.lookupFunction<SolveBoardC, SolveBoardDart>('SolveBoard');
  final smt = lib.lookupFunction<SetMaxThreadsC, SetMaxThreadsDart>('SetMaxThreads');
  smt(1);

  print('═' * 65);
  print('SCENARIO: Trick 2 in progress. West led 8H, North played 2H.');
  print('East still has AH. East to play now.');
  print('─' * 65);
  print('  Remaining hands (in player\'s possession):');
  print('    N: 2H (just played) → only JH left after this card');
  print('    E: AH, 7H   ← East has AH available!');
  print('    S: QH, 9H');
  print('    W: KH       (just led 8H)');
  print('─' * 65);
  print('  Trick so far: W=8♥, N=2♥ played. East (3rd seat) to act.');
  print('  South will play last (4th seat) after East.');
  print('═' * 65);
  print('');

  // ── State: W led 8H, N played 2H, East to play ──────────────────────────
  //
  // state.hands after removing played cards from trick so far:
  //   N: JH only  (2H is in currentTrick, not in hands anymore)
  //   E: AH, 7H   (hasn't played yet)
  //   S: QH, 9H   (hasn't played yet)
  //   W: KH only  (8H is in currentTrick, not in hands anymore)
  //
  // currentTrick.plays = [W_8H, N_2H]  (2 cards played so far)
  // leader of this trick = W
  // NS tricks so far = 0, EW tricks so far = 1 (won trick 1)

  final dealPtr = calloc<Deal>();
  final futPtr = calloc<FutureTricks>();

  // trump = 4 (NT)
  dealPtr.ref.trump = 4;
  // first = who LEADS the CURRENT trick = West = 3
  dealPtr.ref.first = 3; // W

  // Cards already played into the current trick (before East's turn):
  //   play[0] = W played 8H  → suit=H=1, rank=8
  //   play[1] = N played 2H  → suit=H=1, rank=2
  //   play[2] = empty        → 0, 0
  dealPtr.ref.currentTrickSuit[0] = 1; // H
  dealPtr.ref.currentTrickRank[0] = 8; // 8H
  dealPtr.ref.currentTrickSuit[1] = 1; // H
  dealPtr.ref.currentTrickRank[1] = 2; // 2H
  dealPtr.ref.currentTrickSuit[2] = 0;
  dealPtr.ref.currentTrickRank[2] = 0;

  // Remaining cards in hands (NOT yet played to any trick, and NOT in currentTrick):
  //   N: JH (rank 11)
  //   E: AH (rank 14), 7H (rank 7)
  //   S: QH (rank 12), 9H (rank 9)
  //   W: KH (rank 13)
  //
  // remainCards[hand*4 + suit]:  hand: N=0,E=1,S=2,W=3  suit: S=0,H=1,D=2,C=3
  // All hearts (suit=1), so only index hand*4+1 is nonzero.

  dealPtr.ref.remainCards[0*4+1] = rankBit(11);               // N: JH
  dealPtr.ref.remainCards[1*4+1] = rankBit(14) | rankBit(7);  // E: AH, 7H
  dealPtr.ref.remainCards[2*4+1] = rankBit(12) | rankBit(9);  // S: QH, 9H
  dealPtr.ref.remainCards[3*4+1] = rankBit(13);               // W: KH

  // Solve: target=-1 (max), solutions=2 (all optimal), mode=1 (always search)
  final ret = sb(dealPtr.ref, -1, 2, 1, futPtr, 0);
  print('DDS return code: $ret (1=OK)\n');

  // East is EW → "side to play" is EW → score = EW tricks achievable
  final numCands = futPtr.ref.cards.clamp(0, 13);
  print('DDS returned ${futPtr.ref.cards} candidate card(s):\n');

  // How to interpret: DDS scores from EW\'s perspective (EW is side-to-play).
  //   rawScore = EW tricks EW can still win from this state
  //   NS already won: 0.   Remaining tricks including current: ceil((1+2+1+1+2)/4)
  //     Wait — remaining cards = N:1 + E:2 + S:2 + W:1 = 6 in hands
  //     Plus cards in trick already (not resolved): 2
  //     Total unresolved cards = 6 + 2 = 8  →  8/4 = 2 tricks remaining (including current)
  //   NS future tricks = 2 - rawScore
  //   NS total = 0 (already won) + (2 - rawScore)

  const nsTricksSoFar = 0;
  const remainingTricks = 2; // 8 unresolved cards / 4

  int bestNSForEW = 999; // EW wants to minimise NS → track minimum
  final rows = <String>[];
  for (int i = 0; i < numCands; i++) {
    final cSuit = futPtr.ref.suit[i];
    final cRank = futPtr.ref.rank[i];
    final rawScore = futPtr.ref.score[i];
    if (cRank < 2 || cRank > 14) continue;

    // rawScore = EW tricks from this point  →  NS tricks = remaining - rawScore
    final nsFuture = remainingTricks - rawScore;
    final nsTotal = nsTricksSoFar + nsFuture;

    if (nsTotal < bestNSForEW) bestNSForEW = nsTotal;

    rows.add('  ${rankLabel(cRank)}${suitSym(cSuit)} → rawScore=$rawScore '
        '(EW tricks left) → NS future=$nsFuture → NS total=$nsTotal');
  }

  for (final r in rows) print(r);

  print('');
  print('EW optimal play → minimises NS tricks → best NS total = $bestNSForEW');
  print('');

  // Re-read to determine optimality of each candidate
  for (int i = 0; i < numCands; i++) {
    final cSuit = futPtr.ref.suit[i];
    final cRank = futPtr.ref.rank[i];
    final rawScore = futPtr.ref.score[i];
    if (cRank < 2 || cRank > 14) continue;
    final nsFuture = remainingTricks - rawScore;
    final nsTotal = nsTricksSoFar + nsFuture;
    final isOpt = nsTotal == bestNSForEW;
    print('  ${rankLabel(cRank)}${suitSym(cSuit)}: optimal for EW? ${isOpt ? "✅ YES" : "❌ NO — wastes ${nsTotal - bestNSForEW} trick(s)"}');
  }

  calloc.free(dealPtr);
  calloc.free(futPtr);

  print('');
  print('═' * 65);
  print('CONCLUSION:');
  print('  If AH ✅ and 7H ❌ → Bo Haglund WORKS. App bug is elsewhere.');
  print('  If both ✅ → Bo Haglund sees them as tied (layout is flat).');
  print('═' * 65);
}

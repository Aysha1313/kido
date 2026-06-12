import 'dart:ffi';

// ─────────────────────────────────────────────────────────────────────────────
// Bo Haglund Double Dummy Solver — FFI struct bindings
//
// Encoding (from DDS documentation):
//   Suits : Spades=0  Hearts=1  Diamonds=2  Clubs=3  NT=4
//   Hands : North=0   East=1    South=2     West=3
//   Card  : bit N = rank N  (bit 2 = deuce … bit 14 = ace)
//           e.g. Ace  = 1<<14 = 16384
//                King = 1<<13 =  8192
//   Holding: bitmask of cards held in a (hand, suit) pair
//
// Reference: DDS 2.9.0 documentation — Rev AB 2018-08-20
// ─────────────────────────────────────────────────────────────────────────────

// ── deal ─────────────────────────────────────────────────────────────────────

/// The `deal` struct passed to SolveBoard.
///
/// [trump]             Suit encoding (4 = NT / no trump)
/// [first]             The hand that leads the current trick
/// [currentTrickSuit]  Up to 3 already-played cards' suits (0 if empty)
/// [currentTrickRank]  Up to 3 already-played cards' ranks (0 if empty)
/// [remainCards]       [hand][suit] bitmask of remaining cards
final class Deal extends Struct {
  @Int32()
  external int trump;

  @Int32()
  external int first;

  @Array(3)
  external Array<Int32> currentTrickSuit;

  @Array(3)
  external Array<Int32> currentTrickRank;

  /// remainCards[hand][suit] — 4×4 = 16 Uint32 values (inline 2-D array).
  /// DDS lays them out as [N_S, N_H, N_D, N_C, E_S, E_H, E_D, E_C, ...]
  @Array(16)
  external Array<Uint32> remainCards;
}

// ── futureTricks ─────────────────────────────────────────────────────────────

/// The result structure filled by SolveBoard.
///
/// [nodes]   Nodes searched
/// [cards]   Number of candidate cards returned (equivalent ranks merged)
/// [suit]    Suit of each candidate card
/// [rank]    Rank of each candidate card (2–14)
/// [equals]  Holding bitmask of lower-ranked equals for each candidate
/// [score]   Trick count for each candidate card
///            -1 = target not reached
///            -2 = only one legal card (mode 0)
final class FutureTricks extends Struct {
  @Int32()
  external int nodes;

  @Int32()
  external int cards;

  @Array(13)
  external Array<Int32> suit;

  @Array(13)
  external Array<Int32> rank;

  @Array(13)
  external Array<Int32> equals;

  @Array(13)
  external Array<Int32> score;
}

// ── Function typedefs ─────────────────────────────────────────────────────────

/// C signature:
/// int SolveBoard(deal dl, int target, int solutions, int mode,
///                futureTricks* futp, int threadIndex)
typedef SolveBoardC = Int32 Function(
  Deal dl,
  Int32 target,
  Int32 solutions,
  Int32 mode,
  Pointer<FutureTricks> futp,
  Int32 threadIndex,
);

typedef SolveBoardDart = int Function(
  Deal dl,
  int target,
  int solutions,
  int mode,
  Pointer<FutureTricks> futp,
  int threadIndex,
);

/// C signature:
/// int SetMaxThreads(int userThreads)
typedef SetMaxThreadsC = Int32 Function(Int32 userThreads);
typedef SetMaxThreadsDart = int Function(int userThreads);

/// C signature:
/// int FreeMemory()  (returns void in some versions)
typedef FreeMemoryC = Void Function();
typedef FreeMemoryDart = void Function();

// ── Card encoding helpers ─────────────────────────────────────────────────────

/// Convert our rank (2–14) to a DDS holding bitmask bit.
/// e.g. rank 14 (Ace) → bit 14 → 16384
int rankToBit(int rank) => 1 << rank;

/// Convert our suit string ('S','H','D','C') to DDS suit int.
int suitToDds(String suit) {
  switch (suit) {
    case 'S':
      return 0;
    case 'H':
      return 1;
    case 'D':
      return 2;
    case 'C':
      return 3;
    default:
      return 4; // NT
  }
}

/// Convert DDS suit int back to our suit string.
String ddsSuitToStr(int dds) {
  switch (dds) {
    case 0:
      return 'S';
    case 1:
      return 'H';
    case 2:
      return 'D';
    case 3:
      return 'C';
    default:
      return 'N';
  }
}

/// Convert our player string ('N','E','S','W') to DDS hand int.
int playerToDds(String player) {
  switch (player) {
    case 'N':
      return 0;
    case 'E':
      return 1;
    case 'S':
      return 2;
    case 'W':
      return 3;
    default:
      return 0;
  }
}

/// Convert DDS hand int back to our player string.
String ddsHandToPlayer(int hand) {
  switch (hand) {
    case 0:
      return 'N';
    case 1:
      return 'E';
    case 2:
      return 'S';
    case 3:
      return 'W';
    default:
      return 'N';
  }
}

/// DDS return codes
const int ddsReturnNoFault = 1;
const int ddsReturnUnknownFault = -1;
const int ddsReturnZeroCards = -2;
const int ddsReturnTargetTooHigh = -3;
const int ddsReturnDuplicateCards = -4;

/// Decode DDS return code to human-readable string
String ddsErrorString(int code) {
  switch (code) {
    case 1:
      return 'SUCCESS';
    case -1:
      return 'UNKNOWN_FAULT';
    case -2:
      return 'ZERO_CARDS';
    case -3:
      return 'TARGET_TOO_HIGH';
    case -4:
      return 'DUPLICATE_CARDS';
    case -5:
      return 'TARGET_WRONG_LO';
    case -7:
      return 'TARGET_WRONG_HI';
    case -8:
      return 'SOLUTIONS_WRONG_LO';
    case -9:
      return 'SOLUTIONS_WRONG_HI';
    case -10:
      return 'TOO_MANY_CARDS';
    case -12:
      return 'SUIT_OR_RANK_ERROR';
    case -13:
      return 'PLAYED_CARD_STILL_REMAINING';
    case -14:
      return 'CARD_COUNT_ERROR';
    case -15:
      return 'THREAD_INDEX_ERROR';
    case -18:
      return 'TRUMP_WRONG';
    case -19:
      return 'FIRST_WRONG';
    default:
      return 'ERROR_$code';
  }
}

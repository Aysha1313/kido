class BitUtils {
  static Iterable<int> indicesFromMask(int mask) sync* {
    var remaining = mask;
    while (remaining != 0) {
      final lsb = remaining & -remaining;
      final index = lsb.bitLength - 1;
      yield index;
      remaining ^= lsb;
    }
  }

  static int popCount(int mask) => mask.bitCount;

  static bool contains(int mask, int index) => (mask & (1 << index)) != 0;

  static int setBit(int mask, int index) => mask | (1 << index);

  static int clearBit(int mask, int index) => mask & ~(1 << index);
}
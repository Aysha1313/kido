/// Caches solved game positions to avoid recomputing identical states.
///
/// Key  → canonical GameState.key string
/// Value → maximum NS tricks achievable from that state
class TranspositionTable {
  final Map<String, int> _cache = {};

  int get size => _cache.length;

  /// Look up a cached result. Returns null if not found.
  int? get(String key) => _cache[key];

  /// Store a result.
  void put(String key, int value) => _cache[key] = value;

  /// Clear the entire cache.
  void clear() => _cache.clear();

  @override
  String toString() => 'TranspositionTable(entries: ${_cache.length})';
}

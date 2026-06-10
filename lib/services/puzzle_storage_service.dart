import 'package:hive/hive.dart';

import '../core/constants/app_constants.dart';
import '../core/models/puzzle_snapshot.dart';

class PuzzleStorageService {
  Future<Box<dynamic>> _openBox() async {
    if (Hive.isBoxOpen(AppConstants.recentPuzzlesBoxName)) {
      return Hive.box<dynamic>(AppConstants.recentPuzzlesBoxName);
    }
    return Hive.openBox<dynamic>(AppConstants.recentPuzzlesBoxName);
  }

  Future<List<PuzzleSnapshot>> loadRecent({int limit = 12}) async {
    final box = await _openBox();
    final snapshots = box.values
        .whereType<Map>()
        .map((entry) => PuzzleSnapshot.fromMap(Map<String, dynamic>.from(entry)))
        .toList()
      ..sort((left, right) => right.createdAt.compareTo(left.createdAt));

    if (snapshots.length <= limit) {
      return snapshots;
    }
    return snapshots.take(limit).toList(growable: false);
  }

  Future<void> saveSnapshot(PuzzleSnapshot snapshot) async {
    final box = await _openBox();
    await box.put(snapshot.id, snapshot.toMap());

    final allSnapshots = await loadRecent(limit: 1000);
    if (allSnapshots.length <= 20) {
      return;
    }

    final stale = allSnapshots.skip(20);
    for (final entry in stale) {
      await box.delete(entry.id);
    }
  }

  Future<void> deleteSnapshot(String id) async {
    final box = await _openBox();
    await box.delete(id);
  }
}
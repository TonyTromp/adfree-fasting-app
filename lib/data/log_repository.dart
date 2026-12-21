import 'package:drift/drift.dart';

import 'db.dart';

/// Body weight and water intake.
class LogRepository {
  LogRepository(this._db);

  final AppDatabase _db;

  Stream<List<WeightEntry>> watchWeights() {
    final q = _db.select(_db.weightEntries)
      ..orderBy([(w) => OrderingTerm.asc(w.takenAt)]);
    return q.watch();
  }

  Future<void> addWeight(double kg, {DateTime? at}) async {
    await _db.into(_db.weightEntries).insert(WeightEntriesCompanion.insert(
          takenAt: at ?? DateTime.now(),
          kg: kg,
        ));
  }

  Future<void> deleteWeight(int id) async {
    await (_db.delete(_db.weightEntries)..where((w) => w.id.equals(id))).go();
  }

  Stream<List<WaterEntry>> watchWater() {
    final q = _db.select(_db.waterEntries)
      ..orderBy([(w) => OrderingTerm.desc(w.takenAt)]);
    return q.watch();
  }

  Future<void> addWater(int ml, {DateTime? at}) async {
    await _db.into(_db.waterEntries).insert(WaterEntriesCompanion.insert(
          takenAt: at ?? DateTime.now(),
          ml: ml,
        ));
  }

  Future<void> deleteWater(int id) async {
    await (_db.delete(_db.waterEntries)..where((w) => w.id.equals(id))).go();
  }
}

/// Total water for the calendar day containing [day].
int waterTotalForDay(List<WaterEntry> entries, DateTime day) {
  return entries
      .where((e) =>
          e.takenAt.year == day.year && e.takenAt.month == day.month && e.takenAt.day == day.day)
      .fold(0, (sum, e) => sum + e.ml);
}

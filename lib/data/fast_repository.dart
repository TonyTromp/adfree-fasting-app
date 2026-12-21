import 'package:drift/drift.dart';

import '../domain/fasting_protocol.dart';
import 'db.dart';

/// Reads and writes fasts. Elapsed time is always derived from timestamps,
/// so an active fast survives app restarts.
class FastRepository {
  FastRepository(this._db);

  final AppDatabase _db;

  Stream<Fast?> watchActive() {
    final q = _db.select(_db.fasts)..where((f) => f.endTime.isNull());
    return q.watchSingleOrNull().map((row) => row == null ? null : Fast.fromRow(row));
  }

  Future<Fast?> activeFast() async {
    final row = await (_db.select(_db.fasts)..where((f) => f.endTime.isNull())).getSingleOrNull();
    return row == null ? null : Fast.fromRow(row);
  }

  /// Watches all fasts, newest first.
  Stream<List<Fast>> watchAll() {
    final q = _db.select(_db.fasts)
      ..orderBy([(f) => OrderingTerm.desc(f.startTime)]);
    return q.watch().map((rows) => rows.map(Fast.fromRow).toList());
  }

  Future<int> start(FastingProtocol protocol, {DateTime? at}) async {
    if (await activeFast() != null) {
      throw StateError('A fast is already in progress.');
    }
    return _db.into(_db.fasts).insert(FastsCompanion.insert(
          startTime: at ?? DateTime.now(),
          protocolId: protocol.id,
          goalHours: protocol.fastHours,
        ));
  }

  Future<void> stop({DateTime? at}) async {
    final active = await activeFast();
    if (active == null) return;
    await (_db.update(_db.fasts)..where((f) => f.id.equals(active.id)))
        .write(FastsCompanion(endTime: Value(at ?? DateTime.now())));
  }

  /// Adds a finished fast entered by hand (e.g. forgot to log it).
  Future<int> addCompleted(FastingProtocol protocol, {required DateTime start, required DateTime end}) {
    return _db.into(_db.fasts).insert(FastsCompanion.insert(
          startTime: start,
          endTime: Value(end),
          protocolId: protocol.id,
          goalHours: protocol.fastHours,
        ));
  }

  /// Updates a finished fast's schedule and times.
  Future<void> updateCompleted(int id, FastingProtocol protocol, {required DateTime start, required DateTime end}) async {
    await (_db.update(_db.fasts)..where((f) => f.id.equals(id))).write(FastsCompanion(
      startTime: Value(start),
      endTime: Value(end),
      protocolId: Value(protocol.id),
      goalHours: Value(protocol.fastHours),
    ));
  }

  /// Corrects a fast's start (e.g. "I actually stopped eating at 7pm").
  Future<void> editStart(int id, DateTime newStart) async {
    await (_db.update(_db.fasts)..where((f) => f.id.equals(id)))
        .write(FastsCompanion(startTime: Value(newStart)));
  }

  Future<void> editEnd(int id, DateTime newEnd) async {
    await (_db.update(_db.fasts)..where((f) => f.id.equals(id)))
        .write(FastsCompanion(endTime: Value(newEnd)));
  }

  Future<void> delete(int id) async {
    await (_db.delete(_db.fasts)..where((f) => f.id.equals(id))).go();
  }
}

/// App-level view of a fast row.
class Fast {
  const Fast({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.protocolId,
    required this.goalHours,
  });

  final int id;
  final DateTime startTime;
  final DateTime? endTime;
  final String protocolId;
  final int goalHours;

  bool get isActive => endTime == null;

  Duration elapsed([DateTime? now]) => (endTime ?? now ?? DateTime.now()).difference(startTime);

  Duration get goal => Duration(hours: goalHours);

  bool goalReached([DateTime? now]) => elapsed(now) >= goal;

  /// Rebuilt from stored values so custom fasts keep their length.
  FastingProtocol get protocol => protocolId == FastingProtocol.custom
      ? FastingProtocol.customHours(goalHours)
      : FastingProtocol.byId(protocolId);

  static Fast fromRow(FastRow row) => Fast(
        id: row.id,
        startTime: row.startTime,
        endTime: row.endTime,
        protocolId: row.protocolId,
        goalHours: row.goalHours,
      );
}

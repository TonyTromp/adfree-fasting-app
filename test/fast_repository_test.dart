import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fasting_app/data/db.dart';
import 'package:fasting_app/data/fast_repository.dart';
import 'package:fasting_app/domain/fasting_protocol.dart';

void main() {
  late AppDatabase db;
  late FastRepository repo;

  setUp(() {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    repo = FastRepository(db);
  });

  tearDown(() async => db.close());

  final p168 = FastingProtocol.byId('16_8');

  test('start creates an active fast and stop completes it', () async {
    final start = DateTime(2026, 12, 20, 20, 0);
    await repo.start(p168, at: start);

    final active = await repo.activeFast();
    expect(active, isNotNull);
    expect(active!.isActive, isTrue);

    await repo.stop(at: start.add(const Duration(hours: 16)));
    expect(await repo.activeFast(), isNull);

    final all = await repo.watchAll().first;
    expect(all.single.elapsed(), const Duration(hours: 16));
    expect(all.single.goalReached(), isTrue);
  });

  test('cannot start a second fast while one is active', () async {
    await repo.start(p168);
    expect(() => repo.start(p168), throwsStateError);
  });

  test('elapsed for an active fast is derived from the start time', () async {
    final start = DateTime(2026, 12, 20, 8, 0);
    await repo.start(p168, at: start);
    final active = (await repo.activeFast())!;
    expect(active.elapsed(start.add(const Duration(hours: 5))), const Duration(hours: 5));
    expect(active.goalReached(start.add(const Duration(hours: 5))), isFalse);
  });

  test('editStart shifts the start of an active fast', () async {
    final start = DateTime(2026, 12, 20, 8, 0);
    await repo.start(p168, at: start);
    final id = (await repo.activeFast())!.id;

    final corrected = DateTime(2026, 12, 19, 19, 0);
    await repo.editStart(id, corrected);
    expect((await repo.activeFast())!.startTime, corrected);
  });

  test('custom protocol length survives a round trip', () async {
    await repo.start(FastingProtocol.customHours(15));
    final active = (await repo.activeFast())!;
    expect(active.protocol.label, '15:9');
  });

  test('delete removes a fast', () async {
    await repo.start(p168, at: DateTime(2026, 12, 20, 8));
    await repo.stop(at: DateTime(2026, 12, 20, 9));
    final id = (await repo.watchAll().first).single.id;
    await repo.delete(id);
    expect(await repo.watchAll().first, isEmpty);
  });

  test('addCompleted stores a finished fast with the given times', () async {
    final start = DateTime(2026, 12, 19, 20);
    final end = DateTime(2026, 12, 20, 12);
    await repo.addCompleted(p168, start: start, end: end);

    expect(await repo.activeFast(), isNull);
    final all = await repo.watchAll().first;
    expect(all.single.startTime, start);
    expect(all.single.endTime, end);
    expect(all.single.elapsed(), const Duration(hours: 16));
    expect(all.single.goalReached(), isTrue);
  });

  test('updateCompleted changes times and schedule of a finished fast', () async {
    await repo.addCompleted(p168, start: DateTime(2026, 12, 19, 20), end: DateTime(2026, 12, 20, 12));
    final id = (await repo.watchAll().first).single.id;

    final newStart = DateTime(2026, 12, 19, 19);
    final newEnd = DateTime(2026, 12, 20, 11);
    await repo.updateCompleted(id, FastingProtocol.byId('18_6'), start: newStart, end: newEnd);

    final updated = (await repo.watchAll().first).single;
    expect(updated.startTime, newStart);
    expect(updated.endTime, newEnd);
    expect(updated.protocol.label, '18:6');
    expect(updated.goalHours, 18);
  });
}

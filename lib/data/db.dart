import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'db.g.dart';

/// One fast. An active fast has a null [endTime].
@DataClassName('FastRow')
class Fasts extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime().nullable()();
  TextColumn get protocolId => text()();
  IntColumn get goalHours => integer()();
}

/// A body-weight reading in kilograms.
class WeightEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get takenAt => dateTime()();
  RealColumn get kg => real()();
}

/// A water intake event in millilitres.
class WaterEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get takenAt => dateTime()();
  IntColumn get ml => integer()();
}

@DriftDatabase(tables: [Fasts, WeightEntries, WaterEntries])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_open());

  /// For tests: pass an in-memory executor.
  AppDatabase.withExecutor(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(weightEntries);
            await m.createTable(waterEntries);
          }
        },
      );

  static QueryExecutor _open() {
    return LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      return NativeDatabase.createInBackground(File(p.join(dir.path, 'fasting.sqlite')));
    });
  }
}

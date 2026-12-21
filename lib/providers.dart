import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_settings.dart';
import 'data/db.dart';
import 'data/fast_repository.dart';
import 'data/log_repository.dart';
import 'domain/fasting_protocol.dart';
import 'services/notification_service.dart';

/// Overridden in main() with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

/// Overridden in main() with the initialised instance.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => throw UnimplementedError('notificationServiceProvider must be overridden'),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final fastRepositoryProvider = Provider<FastRepository>(
  (ref) => FastRepository(ref.watch(databaseProvider)),
);

final logRepositoryProvider = Provider<LogRepository>(
  (ref) => LogRepository(ref.watch(databaseProvider)),
);

final activeFastProvider = StreamProvider<Fast?>(
  (ref) => ref.watch(fastRepositoryProvider).watchActive(),
);

final allFastsProvider = StreamProvider<List<Fast>>(
  (ref) => ref.watch(fastRepositoryProvider).watchAll(),
);

final weightsProvider = StreamProvider<List<WeightEntry>>(
  (ref) => ref.watch(logRepositoryProvider).watchWeights(),
);

final waterProvider = StreamProvider<List<WaterEntry>>(
  (ref) => ref.watch(logRepositoryProvider).watchWater(),
);

/// Emits every second so timer UI can recompute elapsed time.
final clockProvider = StreamProvider<DateTime>(
  (ref) => Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => AppSettings.fromPrefs(ref.watch(sharedPreferencesProvider));

  Future<void> update(AppSettings Function(AppSettings s) change) async {
    state = change(state);
    await state.save(ref.read(sharedPreferencesProvider));
  }

  Future<void> setEatingWindow(TimeOfDay start, TimeOfDay end) => update((s) => s.copyWith(
        eatingStartMinutes: start.hour * 60 + start.minute,
        eatingEndMinutes: end.hour * 60 + end.minute,
      ));
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

/// Protocol chosen on the timer screen before starting a fast.
class SelectedProtocol extends Notifier<FastingProtocol> {
  @override
  FastingProtocol build() => FastingProtocol.byId(ref.watch(settingsProvider).defaultProtocolId);

  void select(FastingProtocol p) => state = p;
}

final selectedProtocolProvider =
    NotifierProvider<SelectedProtocol, FastingProtocol>(SelectedProtocol.new);

import 'package:flutter_test/flutter_test.dart';
import 'package:fasting_app/domain/stats.dart';

FastRecord done(DateTime start, int hours) => FastRecord(
      start: start,
      end: start.add(Duration(hours: hours)),
      goal: const Duration(hours: 16),
    );

void main() {
  final today = DateTime(2026, 12, 20, 9);

  test('streak counts consecutive goal-met days ending today', () {
    final fasts = [
      done(DateTime(2026, 12, 18, 20), 16),
      done(DateTime(2026, 12, 19, 20), 16),
      done(DateTime(2026, 12, 20, 20), 16), // not yet, starts later today
    ];
    expect(currentStreak(fasts, today), 3);
  });

  test('streak survives until end of today, then counts yesterday', () {
    final fasts = [done(DateTime(2026, 12, 19, 20), 16)];
    expect(currentStreak(fasts, today), 1);
  });

  test('a missed goal breaks the streak', () {
    final fasts = [
      done(DateTime(2026, 12, 18, 20), 16),
      done(DateTime(2026, 12, 19, 20), 10), // short fast
    ];
    expect(currentStreak(fasts, today), 0);
  });

  test('longest streak finds the best run', () {
    final fasts = [
      done(DateTime(2026, 12, 1, 20), 16),
      done(DateTime(2026, 12, 2, 20), 16),
      done(DateTime(2026, 12, 3, 20), 16),
      done(DateTime(2026, 12, 10, 20), 16),
    ];
    expect(longestStreak(fasts), 3);
  });

  test('average ignores active fasts', () {
    final fasts = [
      done(DateTime(2026, 12, 1, 20), 16),
      done(DateTime(2026, 12, 2, 20), 18),
      FastRecord(start: DateTime(2026, 12, 3, 20), end: null, goal: const Duration(hours: 16)),
    ];
    expect(averageCompleted(fasts), const Duration(hours: 17));
  });
}

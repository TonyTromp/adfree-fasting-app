import 'package:flutter_test/flutter_test.dart';
import 'package:fasting_app/domain/schedule.dart';

void main() {
  // 12:00-20:00 eating window = 16 h fast.
  const day = EatingSchedule(startMinutes: 12 * 60, endMinutes: 20 * 60);
  // 20:00-04:00 eating window wraps midnight = 16 h fast.
  const night = EatingSchedule(startMinutes: 20 * 60, endMinutes: 4 * 60);

  test('fastHours is the complement of the window', () {
    expect(day.fastHours, 16);
    // Eating 20:00-04:00 (8 h) leaves a 04:00-20:00 fast (16 h).
    expect(night.fastHours, 16);
  });

  test('isEating respects normal and wrapping windows', () {
    expect(day.isEating(DateTime(2026, 12, 20, 13)), isTrue);
    expect(day.isEating(DateTime(2026, 12, 20, 20)), isFalse);
    expect(night.isEating(DateTime(2026, 12, 20, 23)), isTrue);
    expect(night.isEating(DateTime(2026, 12, 21, 2)), isTrue);
    expect(night.isEating(DateTime(2026, 12, 21, 10)), isFalse);
  });

  test('next fast start is the window end, rolling to tomorrow if past', () {
    expect(day.nextFastStart(DateTime(2026, 12, 20, 13)), DateTime(2026, 12, 20, 20));
    expect(day.nextFastStart(DateTime(2026, 12, 20, 21)), DateTime(2026, 12, 21, 20));
  });
}

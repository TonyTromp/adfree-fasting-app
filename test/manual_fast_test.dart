import 'package:flutter_test/flutter_test.dart';
import 'package:fasting_app/domain/manual_fast.dart';

void main() {
  final now = DateTime(2026, 12, 21, 12);

  test('valid past fast passes', () {
    expect(
      validateManualFast(start: DateTime(2026, 12, 20, 20), end: DateTime(2026, 12, 21, 11), now: now),
      isNull,
    );
  });

  test('end before or equal to start is rejected', () {
    expect(
      validateManualFast(start: DateTime(2026, 12, 20, 20), end: DateTime(2026, 12, 20, 19), now: now),
      isNotNull,
    );
    expect(
      validateManualFast(start: DateTime(2026, 12, 20, 20), end: DateTime(2026, 12, 20, 20), now: now),
      isNotNull,
    );
  });

  test('future end is rejected', () {
    expect(
      validateManualFast(start: DateTime(2026, 12, 21, 8), end: DateTime(2026, 12, 21, 13), now: now),
      "End can't be in the future.",
    );
  });

  test('future start is rejected', () {
    expect(
      validateManualFast(start: DateTime(2026, 12, 21, 13), end: DateTime(2026, 12, 21, 14), now: now),
      "Start can't be in the future.",
    );
  });
}

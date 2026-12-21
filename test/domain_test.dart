import 'package:flutter_test/flutter_test.dart';
import 'package:fasting_app/domain/fasting_phase.dart';
import 'package:fasting_app/domain/fasting_protocol.dart';

void main() {
  group('FastingPhase.forHours', () {
    test('boundaries map to the expected phase', () {
      expect(FastingPhase.forHours(0).title, 'Fed state');
      expect(FastingPhase.forHours(3.99).title, 'Fed state');
      expect(FastingPhase.forHours(4).title, 'Post-absorptive');
      expect(FastingPhase.forHours(8).title, 'Glycogen use');
      expect(FastingPhase.forHours(12).title, 'Fat burning');
      expect(FastingPhase.forHours(16).title, 'Ketosis begins');
      expect(FastingPhase.forHours(24).title, 'Deep ketosis');
      expect(FastingPhase.forHours(48).title, 'Extended fast');
      expect(FastingPhase.forHours(500).title, 'Extended fast');
    });

    test('negative elapsed time is treated as just started', () {
      expect(FastingPhase.forHours(-1).title, 'Fed state');
    });

    test('every phase contains its own start hour', () {
      for (final p in FastingPhase.all) {
        expect(p.contains(p.startHour), isTrue, reason: p.title);
      }
    });

    test('rangeLabel formats bounded and open-ended phases', () {
      expect(FastingPhase.all.first.rangeLabel, '0–4h');
      expect(FastingPhase.all.last.rangeLabel, '48h+');
    });
  });

  group('FastingProtocol', () {
    test('16:8 has 8 eating hours and a 16 h goal', () {
      final p = FastingProtocol.byId('16_8');
      expect(p.label, '16:8');
      expect(p.eatHours, 8);
      expect(p.goal, const Duration(hours: 16));
    });

    test('custom protocol keeps its length', () {
      final p = FastingProtocol.customHours(15);
      expect(p.label, '15:9');
      expect(p.id, FastingProtocol.custom);
    });

    test('unknown id falls back to 16:8', () {
      expect(FastingProtocol.byId('nope').id, '16_8');
    });
  });
}

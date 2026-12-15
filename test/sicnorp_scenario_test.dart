import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:sicnorp/domain/entities/sicnorp_scenario.dart';

void main() {
  group('SicnorpScenario (рулетка «Сыклонить»)', () {
    test('в рулетке ровно 5 сценариев из ТЗ', () {
      expect(SicnorpScenario.values.length, 5);
    });

    test('spin всегда возвращает валидный сценарий', () {
      for (var i = 0; i < 200; i++) {
        expect(SicnorpScenario.values, contains(SicnorpScenario.spin()));
      }
    });

    test('spin с фиксированным Random воспроизводим', () {
      final rnd = math.Random(1);
      final a = SicnorpScenario.spin(random: rnd);
      final b = SicnorpScenario.spin(random: math.Random(1));
      expect(a, b);
    });

    test('сценарии идут в порядке секторов рулетки', () {
      // Порядок важен для секторной отрисовки SicnorpWheel.
      expect(SicnorpScenario.values.map((s) => s.name).toList(), [
        'ghost',
        'schrodinger',
        'voicemail',
        'excuse',
        'roulette',
      ]);
    });
  });
}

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

    test('у каждого сценария есть название и описание', () {
      for (final scenario in SicnorpScenario.values) {
        expect(scenario.title, isNotEmpty);
        expect(scenario.description, isNotEmpty);
      }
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

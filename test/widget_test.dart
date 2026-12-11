import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sicnorp/domain/entities/sicnorp_scenario.dart';
import 'package:sicnorp/features/sicnorp/ui/sicnorp_wheel.dart';

/// Дымовой тест рулетки «Сыклонить» (ТЗ, раздел 9, шаг 3).
/// Файл должен существовать в репозитории: иначе `flutter create .`
/// сгенерирует свой widget_test.dart, ссылающийся на несуществующий MyApp.
void main() {
  testWidgets('SicnorpWheel крутится и возвращает один из 5 сценариев',
      (tester) async {
    SicnorpScenario? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SicnorpWheel(onResult: (scenario) => result = scenario),
          ),
        ),
      ),
    );

    // Анимация только началась — результата ещё нет.
    await tester.pump();
    expect(result, isNull);

    // Длительность анимации рулетки — 2200 мс, даём чуть больше.
    await tester.pump(const Duration(milliseconds: 2400));
    expect(result, isNotNull);
    expect(SicnorpScenario.values, contains(result));
  });
}

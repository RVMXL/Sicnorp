import 'dart:math';

/// Пять сценариев рулетки «Сыклонить» (основное ТЗ, раздел 7).
///
/// Порядок значений важен: он соответствует секторам рулетки в
/// [SicnorpWheel] (lib/features/sicnorp/ui/sicnorp_wheel.dart).
/// Локализованные названия и исходы — SicnorpL10n.sicnorpScenarioName /
/// sicnorpScenarioOutcome.
enum SicnorpScenario {
  ghost,
  schrodinger,
  voicemail,
  excuse,
  roulette;

  static SicnorpScenario spin({Random? random}) {
    final rnd = random ?? Random();
    return SicnorpScenario.values[rnd.nextInt(SicnorpScenario.values.length)];
  }
}

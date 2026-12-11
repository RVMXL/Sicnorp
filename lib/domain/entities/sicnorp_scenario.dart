import 'dart:math';

/// Пять сценариев «Сыклонить» (ТЗ, раздел 7).
///
/// Порядок значений важен: он соответствует секторам рулетки в
/// [SicnorpWheel] (lib/features/sicnorp/ui/sicnorp_wheel.dart).
enum SicnorpScenario {
  ghost('Бесконечный гудок', 'Сессия остаётся в ringing — звонящий слушает гудки вечно'),
  schrodinger('Шрёдингер', 'Бульканье и помехи, через 3 секунды — фейковая ошибка соединения'),
  voicemail('Кринж-автоответчик', 'Голосовой секретарь принимает звонок и вешает трубку'),
  excuse('Алиби в один клик', 'Отказ звонка и мгновенная абсурдная отмазка звонящему'),
  roulette('Социальная рулетка', 'Звонок уходит случайному онлайн-незнакомцу приложения');

  const SicnorpScenario(this.title, this.description);

  final String title;
  final String description;

  static SicnorpScenario spin() {
    final values = SicnorpScenario.values;
    return values[Random().nextInt(values.length)];
  }
}

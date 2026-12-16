import 'package:flutter/material.dart';

/// 17 кнопок «Полного пульта хаоса» (доп. ТЗ, механика-расширение).
///
/// Порядок значений = порядок кнопок в «созвездии» на экране входящего
/// вызова. Названия строго по глоссарию (RU: «Сыклонить»… «Порить»,
/// EN: Sicnorp… Pord) — берутся из [SicnorpL10n.chaosName].
enum ChaosAction {
  sicnorp,
  orote,
  hah,
  lazor,
  zanter,
  stob,
  mandrech,
  loglop,
  nobuse,
  daridel,
  stalioze,
  ragger,
  shirito,
  tomrin,
  kalala,
  borik,
  pord,
}

/// Данные одной кнопки мема: цвет, поворот иконки трубки и место в
/// «созвездии» (референс «пример кнопок»).
class ChaosButton {
  const ChaosButton(
    this.action, {
    required this.color,
    required this.iconRotation,
    required this.position,
    this.filled = true,
    this.radius = 23,
  });

  final ChaosAction action;

  /// Цвет кнопки из референса пульта («Синяя», «Серое кольцо»,
  /// «Коричневая»...).
  final Color color;

  /// Угол, под которым иконка трубки стоит в «созвездии».
  final double iconRotation;

  /// Дробная позиция центра кнопки в полотне созвездия:
  /// Alignment(-1..1, -1..1), (0, 0) — центр полотна.
  final Alignment position;

  /// Для «Оротить» — серое кольцо: иконка на незакрашенном фоне.
  final bool filled;

  /// Радиус кнопки в полотне созвездия (логические пиксели).
  final double radius;

  /// Все 17 кнопок; позиции повторяют референс-скрин пульта:
  /// «Отклонить» сверху, «Оротить» — серое кольцо в центре,
  /// остальные рассыпаны вокруг с подписями под кнопками.
  static const List<ChaosButton> constellation = [
    // Центр — «Оротить», серое кольцо.
    ChaosButton(
      ChaosAction.orote,
      color: Color(0xFF9AA7B4),
      iconRotation: 0.6,
      position: Alignment(0, 0),
      filled: false,
      radius: 27,
    ),
    // Верхний ярус.
    ChaosButton(
      ChaosAction.stob,
      color: Color(0xFFD68B18),
      iconRotation: 0.35,
      position: Alignment(-0.38, -0.70),
      radius: 24,
    ),
    ChaosButton(
      ChaosAction.zanter,
      color: Color(0xFF9B27C8),
      iconRotation: -1.1,
      position: Alignment(0.32, -0.70),
      radius: 24,
    ),
    // Второй ярус.
    ChaosButton(
      ChaosAction.loglop,
      color: Color(0xFFD2A818),
      iconRotation: 1.2,
      position: Alignment(-0.68, -0.44),
      radius: 23,
    ),
    ChaosButton(
      ChaosAction.stalioze,
      color: Color(0xFFC723BE),
      iconRotation: -1.3,
      position: Alignment(-0.08, -0.46),
      radius: 24,
    ),
    ChaosButton(
      ChaosAction.hah,
      color: Color(0xFF7E4A20),
      iconRotation: -0.5,
      position: Alignment(0.27, -0.33),
      radius: 24,
    ),
    ChaosButton(
      ChaosAction.mandrech,
      color: Color(0xFF4B0FC8),
      iconRotation: -0.75,
      position: Alignment(0.68, -0.36),
      radius: 24,
    ),
    // Третий ярус.
    ChaosButton(
      ChaosAction.daridel,
      color: Color(0xFF2C5FCC),
      iconRotation: 0.55,
      position: Alignment(-0.39, -0.14),
      radius: 24,
    ),
    ChaosButton(
      ChaosAction.nobuse,
      color: Color(0xFFD9C511),
      iconRotation: -0.3,
      position: Alignment(-0.80, 0.06),
      radius: 24,
    ),
    ChaosButton(
      ChaosAction.borik,
      color: Color(0xFF8B8B1F),
      iconRotation: 1.0,
      position: Alignment(0.35, 0.10),
      radius: 24,
    ),
    ChaosButton(
      ChaosAction.pord,
      color: Color(0xFF1810A8),
      iconRotation: -0.45,
      position: Alignment(0.77, 0.05),
      radius: 24,
    ),
    // Четвёртый ярус.
    ChaosButton(
      ChaosAction.ragger,
      color: Color(0xFF3F8272),
      iconRotation: 1.45,
      position: Alignment(-0.31, 0.30),
      radius: 23,
    ),
    ChaosButton(
      ChaosAction.lazor,
      color: Color(0xFF1D6B33),
      iconRotation: 0.9,
      position: Alignment(0.05, 0.33),
      radius: 24,
    ),
    ChaosButton(
      ChaosAction.sicnorp,
      color: Color(0xFF2416C8),
      iconRotation: 0,
      position: Alignment(0.61, 0.36),
      radius: 25,
    ),
    // Нижний ярус.
    ChaosButton(
      ChaosAction.shirito,
      color: Color(0xFF3ECB63),
      iconRotation: -0.85,
      position: Alignment(-0.40, 0.64),
      radius: 23,
    ),
    ChaosButton(
      ChaosAction.kalala,
      color: Color(0xFF4A9BD5),
      iconRotation: -0.15,
      position: Alignment(0.32, 0.65),
      radius: 23,
    ),
    ChaosButton(
      ChaosAction.tomrin,
      color: Color(0xFF2FC7B5),
      iconRotation: 0.2,
      position: Alignment(-0.02, 0.85),
      radius: 23,
    ),
  ];
}

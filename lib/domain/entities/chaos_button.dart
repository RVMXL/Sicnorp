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

/// Данные одной кнопки мема: цвет, поворот иконки трубки.
class ChaosButton {
  const ChaosButton(
    this.action, {
    required this.color,
    required this.iconRotation,
    this.filled = true,
  });

  final ChaosAction action;

  /// Цвет кнопки из доп. ТЗ («Синяя», «Серое кольцо», «Коричневая»...).
  final Color color;

  /// На угол, под которым иконка трубки в «созвездии».
  final double iconRotation;

  /// Для «Оротить» — серое кольцо: иконка на незакрашенном фоне.
  final bool filled;

  /// Все 17 кнопок в порядке «созвездия».
  static const List<ChaosButton> constellation = [
    ChaosButton(ChaosAction.sicnorp, color: Color(0xFF2E9BFF), iconRotation: 0),
    ChaosButton(ChaosAction.orote,
        color: Color(0xFF9AA7B4), iconRotation: 0.6, filled: false),
    ChaosButton(ChaosAction.hah, color: Color(0xFF8B5E3C), iconRotation: -0.5),
    ChaosButton(ChaosAction.lazor, color: Color(0xFF1F7A4D), iconRotation: 0.9),
    ChaosButton(ChaosAction.zanter,
        color: Color(0xFF9B59D0), iconRotation: -1.1),
    ChaosButton(ChaosAction.stob,
        color: Color(0xFFD4A017), iconRotation: 0.35),
    ChaosButton(ChaosAction.mandrech,
        color: Color(0xFF2FA8FF), iconRotation: -0.75),
    ChaosButton(ChaosAction.loglop,
        color: Color(0xFFFFD335), iconRotation: 1.2),
    ChaosButton(ChaosAction.nobuse,
        color: Color(0xFF9BE04A), iconRotation: -0.3),
    ChaosButton(ChaosAction.daridel,
        color: Color(0xFF6C7BFF), iconRotation: 0.55),
    ChaosButton(ChaosAction.stalioze,
        color: Color(0xFFFF5FB0), iconRotation: -1.3),
    ChaosButton(ChaosAction.ragger,
        color: Color(0xFF7E9B8A), iconRotation: 1.45),
    ChaosButton(ChaosAction.shirito,
        color: Color(0xFF8FE07A), iconRotation: -0.85),
    ChaosButton(ChaosAction.tomrin,
        color: Color(0xFF33C6C6), iconRotation: 0.2),
    ChaosButton(ChaosAction.kalala,
        color: Color(0xFF7FC8F8), iconRotation: -0.15),
    ChaosButton(ChaosAction.borik,
        color: Color(0xFFA8A33C), iconRotation: 1.0),
    ChaosButton(ChaosAction.pord,
        color: Color(0xFF274690), iconRotation: -0.45),
  ];
}

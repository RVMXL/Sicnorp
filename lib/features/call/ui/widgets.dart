import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../domain/entities/chaos_button.dart';
import '../../../l10n/app_l10n.dart';

/// Кнопка мема в «созвездии» на экране входящего вызова.
///
/// Круглая цветная кнопка с иконкой трубки под своим углом; при долгом
/// нажатии показывает подсказку (название строго по глоссарию + что
/// делает эффект).
class ChaosButtonWidget extends StatelessWidget {
  const ChaosButtonWidget({
    super.key,
    required this.button,
    required this.onPressed,
  });

  final ChaosButton button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = SicnorpL10n.of(context);
    return Tooltip(
      message: '${l10n.chaosName(button.action)} — '
          '${l10n.chaosEffectTitle(button.action)}',
      triggerMode: TooltipTriggerMode.longPress,
      preferBelow: false,
      child: SizedBox(
        width: button.radius * 2,
        height: button.radius * 2,
        child: Material(
          color: button.filled ? button.color : Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Center(
              child: button.filled
                  ? Transform.rotate(
                      angle: button.iconRotation,
                      child: Icon(
                        Icons.call,
                        size: button.radius,
                        color: Colors.white,
                      ),
                    )
                  // «Оротить» — серое кольцо: прозрачный круг с толстым
                  // кольцом-иконкой почти во всю ширину кнопки.
                  : _RingIcon(
                      size: button.radius * 1.7,
                      color: button.color,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Толстое серое кольцо «Оротить» — как на референсе: почти во всю
/// ширину кнопки, с полой серединой.
class _RingIcon extends StatelessWidget {
  const _RingIcon({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _RingPainter(color: color),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.3;
    canvas.drawCircle(
      size.center(Offset.zero),
      (size.width - stroke) / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Полотно «созвездия» пульта хаоса — по референсу «пример кнопок»:
/// вся пультовая стоит внизу экрана входящего вызова одним кластером,
/// «Отклонить» сверху, «Оротить» — серое кольцо в центре, «Принять»
/// слева-снизу, остальные кнопки рассыпаны вокруг, подписи под каждой.
///
/// Ширина полотна фиксированная (400), высота подбирается экраном под
/// свободное место; результат масштабируется FittedBox-ом.
class CallConstellation extends StatelessWidget {
  const CallConstellation({
    super.key,
    required this.onButtonPressed,
    required this.onAccept,
    required this.onDecline,
    this.height = 620,
  });

  final ValueChanged<ChaosAction> onButtonPressed;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  /// Высота полотна. Сетка рядов рассчитана на 620: при 7 рядах с шагом
  /// 0.267 между подписью и кнопкой следующего ряда остаётся зазор.
  /// Ниже 620 ряды начинают слипаться, поэтому экран не сжимает полотно;
  /// на высоких экранах полотну отдаётся больше места (до 700), чтобы
  /// внизу не оставалось пустых полей.
  final double height;

  /// Позиции стандартных кнопок звонка в полотне: «Отклонить» — первый
  /// ряд, «Принять» — вровень с «Раггрить»/«Лазорить»/«Сыклонить».
  static const Alignment _declinePos = Alignment(-0.02, -0.80);
  static const Alignment _acceptPos = Alignment(-0.65, 0.267);
  static const Color _acceptColor = Color(0xFF22B14C);

  @override
  Widget build(BuildContext context) {
    final l10n = SicnorpL10n.of(context);
    return SizedBox(
      width: 400,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final button in ChaosButton.constellation)
            _ConstellationItem(
              position: button.position,
              label: l10n.chaosName(button.action),
              child: ChaosButtonWidget(
                button: button,
                onPressed: () => onButtonPressed(button.action),
              ),
            ),
          _ConstellationItem(
            position: _declinePos,
            label: l10n.decline,
            child: _PlainCallButton(
              color: AppTheme.danger,
              icon: Icons.call_end,
              radius: 26,
              onPressed: onDecline,
            ),
          ),
          _ConstellationItem(
            position: _acceptPos,
            label: l10n.accept,
            child: _PlainCallButton(
              color: _acceptColor,
              icon: Icons.call,
              radius: 26,
              onPressed: onAccept,
            ),
          ),
        ],
      ),
    );
  }
}

/// Кнопка пульта с подписью под ней; в полотне стоит по дробной позиции
/// (Positioned.fill + Align — центр колонки в заданной точке).
class _ConstellationItem extends StatelessWidget {
  const _ConstellationItem({
    required this.position,
    required this.label,
    required this.child,
  });

  final Alignment position;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Align(
        alignment: position,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                height: 1.05,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Стандартная круглая кнопка звонка (Принять/Отклонить) в созвездии —
/// та же геометрия, что у ChaosButtonWidget, но с произвольными цветом
/// и иконкой.
class _PlainCallButton extends StatelessWidget {
  const _PlainCallButton({
    required this.color,
    required this.icon,
    required this.radius,
    required this.onPressed,
  });

  final Color color;
  final IconData icon;
  final double radius;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Center(child: Icon(icon, size: radius, color: Colors.white)),
        ),
      ),
    );
  }
}

/// Аватар мок-контакта: цветной круг с эмодзи (в офлайн-демо фото не
/// грузим — см. правило про сжатие аватаров).
class FriendAvatar extends StatelessWidget {
  const FriendAvatar({
    super.key,
    required this.color,
    required this.emoji,
    this.radius = 34,
    this.pulsing = false,
  });

  final Color color;
  final String emoji;
  final double radius;
  final bool pulsing;

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.25),
        border: Border.all(color: color, width: 3),
      ),
      child: Center(
        child: Text(emoji, style: TextStyle(fontSize: radius * 0.9)),
      ),
    );
    if (!pulsing) return avatar;
    return _Pulsing(child: avatar);
  }
}

/// Пульсация аватара во время звонка.
class _Pulsing extends StatefulWidget {
  const _Pulsing({required this.child});

  final Widget child;

  @override
  State<_Pulsing> createState() => _PulsingState();
}

class _PulsingState extends State<_Pulsing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  late final Animation<double> _scale =
      Tween(begin: 0.96, end: 1.06).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: _scale, child: widget.child);
  }
}

/// Анимированная звуковая волна для HUD симулятора и активного звонка.
class Waveform extends StatefulWidget {
  const Waveform({
    super.key,
    required this.active,
    this.color = AppTheme.accent,
    this.bars = 28,
    this.height = 64,
  });

  /// true — «аудио идёт» (волна бурлит), false — покой.
  final bool active;
  final Color color;
  final int bars;
  final double height;

  @override
  State<Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<Waveform> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: CustomPaint(
        painter: _WavePainter(
          progress: _controller,
          active: widget.active,
          color: widget.color,
          bars: widget.bars,
          repaint: _controller,
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.progress,
    required this.active,
    required this.color,
    required this.bars,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final Animation<double> progress;
  final bool active;
  final Color color;
  final int bars;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = active ? color : Colors.white24
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.0;
    final t = progress.value;
    final step = size.width / bars;
    for (var i = 0; i < bars; i++) {
      final phase = t * 6 + i * 0.9;
      final wave = (active ? 1.0 : 0.12) *
          (0.35 +
              0.65 *
                  (0.5 + 0.5 * _pseudoWave(phase, i)));
      final barHeight = size.height * 0.15 + size.height * 0.75 * wave;
      final x = step * i + step / 2;
      canvas.drawLine(
        Offset(x, (size.height - barHeight) / 2),
        Offset(x, (size.height + barHeight) / 2),
        paint,
      );
    }
  }

  /// Псевдо-волна: комбинированные синусы, чтобы бар «дышал» неравномерно.
  double _pseudoWave(double phase, int index) {
    final v = 0.6 * math.sin(phase) + 0.4 * math.sin(phase * 1.7 + index);
    return v.clamp(-1.0, 1.0);
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) =>
      oldDelegate.active != active;
}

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
    this.radius = 27,
  });

  final ChaosButton button;
  final VoidCallback onPressed;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final l10n = SicnorpL10n.of(context);
    return Tooltip(
      message: '${l10n.chaosName(button.action)} — '
          '${l10n.chaosEffectTitle(button.action)}',
      triggerMode: TooltipTriggerMode.longPress,
      preferBelow: false,
      child: SizedBox(
        width: radius * 2,
        height: radius * 2,
        child: Material(
          color: button.filled ? button.color : Colors.transparent,
          shape: CircleBorder(
            side: button.filled
                ? BorderSide.none
                : BorderSide(color: button.color, width: 3),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Center(
              child: Transform.rotate(
                angle: button.iconRotation,
                child: Icon(
                  Icons.call,
                  size: radius,
                  color: button.filled ? Colors.white : button.color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Плашка-«созвездие» из 17 кнопок.
class ChaosConstellation extends StatelessWidget {
  const ChaosConstellation({
    super.key,
    required this.onButtonPressed,
    this.compact = false,
  });

  final ValueChanged<ChaosAction> onButtonPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final buttons = ChaosButton.constellation;
    final radius = compact ? 21.0 : 27.0;
    return Wrap(
      spacing: compact ? 8 : 12,
      runSpacing: compact ? 8 : 10,
      alignment: WrapAlignment.center,
      children: [
        for (final button in buttons)
          ChaosButtonWidget(
            button: button,
            radius: radius,
            onPressed: () => onButtonPressed(button.action),
          ),
      ],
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

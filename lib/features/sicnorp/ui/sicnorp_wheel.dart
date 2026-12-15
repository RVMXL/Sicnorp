import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../domain/entities/sicnorp_scenario.dart';

/// Анимация рулетки «Сыклонить» (основное ТЗ, раздел 9).
///
/// Указатель сверху, 5 секторов; порядок секторов = порядок значений
/// [SicnorpScenario.values]. Подписи секторов передаются снаружи —
/// строго по глоссарию для текущего языка (SicnorpL10n
/// .sicnorpScenarioName).
class SicnorpWheel extends StatefulWidget {
  const SicnorpWheel({
    super.key,
    required this.labels,
    required this.onResult,
    this.size = 300,
  });

  final ValueChanged<SicnorpScenario> onResult;
  final double size;

  /// Подписи 5 секторов (порядок = порядок SicnorpScenario.values).
  final List<String> labels;

  @override
  State<SicnorpWheel> createState() => _SicnorpWheelState();
}

class _SicnorpWheelState extends State<SicnorpWheel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  late final SicnorpScenario _target = SicnorpScenario.spin();

  static const double _sectorAngle = 2 * pi / 5;
  static const int _fullTurns = 4;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_onStatus);
    _controller.forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.onResult(_target);
    }
  }

  /// Итоговый угол: несколько полных оборотов плюс доворот так, чтобы
  /// верхний указатель встал на сектор выпавшего сценария.
  double get _finalRotation =>
      _fullTurns * 2 * pi + (2 * pi - _target.index * _sectorAngle);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, _) {
          final angle = _curve.value * _finalRotation;
          return CustomPaint(
            painter: _WheelPainter(
              rotation: angle,
              labels: widget.labels,
            ),
            size: Size(widget.size, widget.size),
          );
        },
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter({required this.rotation, required this.labels});

  final double rotation;
  final List<String> labels;

  static const List<Color> colors = [
    AppTheme.accent,
    AppTheme.wheelAccent,
    Color(0xFFFFB020),
    Color(0xFF2E9BFF),
    AppTheme.danger,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final sector = 2 * pi / labels.length;
    final rect = Rect.fromCircle(center: center, radius: radius);

    for (var i = 0; i < labels.length; i++) {
      final start = rotation + i * sector;
      canvas.drawArc(rect, start, sector, true, Paint()..color = colors[i]);
    }

    for (var i = 0; i < labels.length; i++) {
      final mid = rotation + i * sector + sector / 2;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(mid);
      canvas.translate(radius * 0.62, 0);
      canvas.rotate(pi / 2);
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: radius * 0.42);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    canvas.drawCircle(
      center,
      radius - 3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.white24,
    );
    canvas.drawCircle(center, 30, Paint()..color = AppTheme.background);

    final pointer = Path()
      ..moveTo(center.dx - 12, 4)
      ..lineTo(center.dx + 12, 4)
      ..lineTo(center.dx, 32)
      ..close();
    canvas.drawShadow(pointer, Colors.black, 4, true);
    canvas.drawPath(pointer, Paint()..color = AppTheme.accent);
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) =>
      oldDelegate.rotation != rotation || oldDelegate.labels != labels;
}

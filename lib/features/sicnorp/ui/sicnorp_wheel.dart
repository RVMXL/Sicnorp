import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../domain/entities/sicnorp_scenario.dart';

/// Анимация рулетки «Сыклонить» (ТЗ, раздел 9).
///
/// Указатель сверху, 5 секторов; порядок секторов = порядок значений
/// [SicnorpScenario.values]. Крутится один раз и возвращает сценарий.
class SicnorpWheel extends StatefulWidget {
  const SicnorpWheel({super.key, required this.onResult, this.size = 300});

  final ValueChanged<SicnorpScenario> onResult;
  final double size;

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
            painter: _WheelPainter(rotation: angle),
            size: Size(widget.size, widget.size),
          );
        },
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter({required this.rotation});

  final double rotation;

  static const List<Color> colors = [
    AppTheme.accent,
    AppTheme.wheelAccent,
    Color(0xFFFFB020),
    Color(0xFF2E9BFF),
    AppTheme.danger,
  ];

  static const List<String> labels = [
    'Гудок',
    'Шрёдингер',
    'Секретарь',
    'Алиби',
    'Рулетка',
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
      )..layout();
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
      oldDelegate.rotation != rotation;
}

/// Диалог рулетки на экране входящего звонка.
Future<SicnorpScenario?> showSicnorpWheelDialog(BuildContext context) {
  return showDialog<SicnorpScenario>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppTheme.surface,
      title: const Text(
        'Сыклонить?',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: 320,
        child: SicnorpWheel(
          onResult: (scenario) => Navigator.of(dialogContext).pop(scenario),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Отмена'),
        ),
      ],
    ),
  );
}

/// Отладочная кнопка «Тест рулетки» (ТЗ, раздел 9, шаг 3):
/// сценарий крутится без реального звонка.
class TestWheelScreen extends StatefulWidget {
  const TestWheelScreen({super.key});

  @override
  State<TestWheelScreen> createState() => _TestWheelScreenState();
}

class _TestWheelScreenState extends State<TestWheelScreen> {
  int _spin = 0;
  SicnorpScenario? _result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Тест рулетки')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SicnorpWheel(
                key: ValueKey(_spin),
                size: 300,
                onResult: (scenario) => setState(() => _result = scenario),
              ),
              const SizedBox(height: 32),
              if (_result != null) ...[
                Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          _result!.title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _result!.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              FilledButton.icon(
                onPressed: () => setState(() {
                  _spin++;
                  _result = null;
                }),
                icon: const Icon(Icons.casino),
                label: const Text('Крутить ещё'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

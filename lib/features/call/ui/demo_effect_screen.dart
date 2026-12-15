import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../../core/theme.dart';
import '../../../data/services/demo_audio_engine.dart';
import '../../../data/services/voice_fx.dart';
import '../../../domain/entities/chaos_button.dart';
import '../../../domain/entities/mock_friend.dart';
import '../../../domain/entities/sicnorp_scenario.dart';
import '../../../injection.dart';
import '../../../l10n/app_l10n.dart';
import '../../sicnorp/ui/sicnorp_wheel.dart';
import 'widgets.dart';

enum _MicStage { idle, countdown, recording, processing, done, failed }

/// Симулятор эффекта (Demo Mode) — сердце офлайн-демо.
///
/// Показывает наглядно, что происходит в линии при нажатии любой из
/// 17 кнопок пульта хаоса:
///  * HUD «Что слышит собеседник»: волна, описание, шаги маршрутизации
///    аудио (например, «Микрофон заглушен → включена эхо-петля 1.5 сек»);
///  * реальная аудио-демонстрация: голос мок-актёра из assets с наложенным
///    эффектом (помехи, лифтовая музыка, смех, пиканье, питч-шифт,
///    ускорение, реверс, рулетка «Сыклонить»);
///  * «Живой тест микрофона»: 3 секунды записи — и ваш голос искажается
///    выбранной кнопкой.
class DemoEffectScreen extends StatefulWidget {
  const DemoEffectScreen({super.key, required this.friend, required this.action});

  final MockFriend friend;
  final ChaosAction action;

  @override
  State<DemoEffectScreen> createState() => _DemoEffectScreenState();
}

class _DemoEffectScreenState extends State<DemoEffectScreen> {
  bool _playing = false;
  SicnorpScenario? _scenario;
  String? _spinningHint;
  final List<String> _visibleRoutes = [];
  List<String> _pendingRoutes = const [];
  Timer? _routeTimer;

  // Живой тест микрофона.
  _MicStage _micStage = _MicStage.idle;
  int _countdown = 3;
  WavPcm? _micResult;
  final AudioRecorder _recorder = AudioRecorder();

  StreamSubscription<void>? _playerDone;

  ChaosButton get _button => ChaosButton.constellation
      .firstWhere((b) => b.action == widget.action);

  bool get _isStalioze => widget.action == ChaosAction.stalioze;

  @override
  void dispose() {
    _playerDone?.cancel();
    _routeTimer?.cancel();
    _recorder.dispose();
    getIt<DemoAudioEngine>().stop();
    super.dispose();
  }

  // ---------------------------------------------------------- демо-клип

  Future<void> _playDemo() async {
    final engine = getIt<DemoAudioEngine>();
    final l10n = SicnorpL10n.of(context);
    _pendingRoutes = l10n.chaosRouting(widget.action);
    setState(() {
      // Первый шаг маршрутизации виден сразу, остальные раскрываются
      // по ходу проигрывания (_startRouteReveal).
      _visibleRoutes
        ..clear()
        ..addAll(_pendingRoutes.take(1));
      if (widget.action == ChaosAction.sicnorp) {
        _scenario = null;
        _spinningHint = l10n.sicnorpSpinning;
        _playing = true;
      } else {
        _spinningHint = null;
        _playing = true;
      }
    });

    SicnorpScenario? scenario;
    if (widget.action == ChaosAction.sicnorp) {
      // Рулетка: крутим колесо (та же анимация, что и в оригинале),
      // затем играем выпавший сценарий.
      scenario = await _spinWheel();
      if (!mounted || scenario == null) return;
    }

    _listenPlayerDone();
    _startRouteReveal();
    await engine.playEffect(
      SicnorpL10n.of(context).locale,
      widget.action,
      forcedScenario: scenario,
    );
    if (mounted) {
      setState(() {
        _scenario = scenario;
        _spinningHint = null;
      });
    }
  }

  /// Шаги маршрутизации аудио появляются по очереди во время проигрывания.
  void _startRouteReveal() {
    _routeTimer?.cancel();
    var shown = 1;
    _routeTimer = Timer.periodic(const Duration(milliseconds: 1100), (t) {
      if (!mounted || shown >= _pendingRoutes.length) {
        t.cancel();
        return;
      }
      setState(() {
        _visibleRoutes.add(_pendingRoutes[shown]);
        shown++;
      });
    });
  }

  /// Прокрутка рулетки «Сыклонить» с ожиданием результата.
  Future<SicnorpScenario?> _spinWheel() {
    final completer = Completer<SicnorpScenario?>();
    showDialog<SicnorpScenario>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      builder: (dialogContext) {
        final l10n = SicnorpL10n.of(dialogContext);
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          title: Text(l10n.chaosName(ChaosAction.sicnorp)),
          content: SizedBox(
            width: 280,
            child: SicnorpWheel(
              size: 250,
              labels: [
                for (final scenario in SicnorpScenario.values)
                  l10n.sicnorpScenarioName(scenario),
              ],
              onResult: (scenario) {
                Navigator.of(dialogContext).pop(scenario);
                if (!completer.isCompleted) completer.complete(scenario);
              },
            ),
          ),
        );
      },
    ).then((value) {
      if (!completer.isCompleted) completer.complete(value);
    });
    return completer.future;
  }

  void _listenPlayerDone() {
    _playerDone?.cancel();
    _playerDone = getIt<DemoAudioEngine>().listenComplete(() {
      if (mounted) {
        setState(() {
          _playing = false;
          _spinningHint = null;
        });
      }
    });
  }

  Future<void> _stop() async {
    _routeTimer?.cancel();
    await getIt<DemoAudioEngine>().stop();
    if (mounted) {
      setState(() {
        _playing = false;
        _visibleRoutes.clear();
      });
    }
  }

  // ------------------------------------------------- живой тест микрофона

  Future<void> _startMicTest() async {
    final locale = SicnorpL10n.of(context).locale;
    final permission = await Permission.microphone.request();
    if (!permission.isGranted) {
      if (mounted) setState(() => _micStage = _MicStage.failed);
      return;
    }
    for (var i = 3; i >= 1; i--) {
      if (!mounted) return;
      setState(() {
        _micStage = _MicStage.countdown;
        _countdown = i;
      });
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    if (!mounted) return;
    setState(() => _micStage = _MicStage.recording);

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/sicnorp_mic_${DateTime.now().millisecondsSinceEpoch}.wav';
    try {
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: kDemoSampleRate,
          numChannels: 1,
        ),
        path: path,
      );
      await Future<void>.delayed(const Duration(seconds: 3));
      final recorded = await _recorder.stop();
      if (recorded == null) throw const FileSystemException('no file');
      final bytes = await File(recorded).readAsBytes();
      final mic = WavPcm.decode(Uint8List.fromList(bytes));

      setState(() => _micStage = _MicStage.processing);
      // Дадим UI дорисовать состояние обработки.
      await Future<void>.delayed(const Duration(milliseconds: 120));

      final engine = getIt<DemoAudioEngine>();
      await engine.loadSources(locale);
      final result = engine.composer.composeMicEffect(widget.action, mic);
      _micResult = result;
      await engine.playBuffer(result);
      if (mounted) setState(() => _micStage = _MicStage.done);
      _listenPlayerDone();
    } on Object {
      if (mounted) setState(() => _micStage = _MicStage.failed);
    }
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final l10n = SicnorpL10n.of(context);
    final button = _button;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(l10n.demoModeTitle),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: button.color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              l10n.demoModeBadge,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: button.color,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Шапка кнопки: цвет + название строго по глоссарию.
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: button.filled
                          ? button.color
                          : Colors.transparent,
                      border: button.filled
                          ? null
                          : Border.all(color: button.color, width: 3),
                    ),
                    child: Center(
                      child: Transform.rotate(
                        angle: button.iconRotation,
                        child: Icon(
                          Icons.call,
                          color: button.filled ? Colors.white : button.color,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.chaosName(button.action),
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.chaosEffectTitle(button.action),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.chaosDescription(button.action),
              style: const TextStyle(fontSize: 14, height: 1.45),
            ),
            const SizedBox(height: 16),

            // HUD «Что слышит собеседник».
            _HudPanel(
              l10n: l10n,
              playing: _playing,
              scenario: _scenario,
              spinningHint: _spinningHint,
              routes: _visibleRoutes,
            ),
            const SizedBox(height: 14),

            // Управление демо-клипом.
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _playing ? _stop : _playDemo,
                    icon: Icon(_playing ? Icons.stop : Icons.play_arrow),
                    label: Text(_playing
                        ? l10n.stop
                        : (_visibleRoutes.isEmpty ? l10n.playDemo : l10n.replayDemo)),
                  ),
                ),
              ],
            ),

            // Авто-суфлёр: поле ввода + TTS.
            if (_isStalioze) ...[
              const SizedBox(height: 16),
              _StaliozePanel(l10n: l10n),
            ],

            // Живой тест микрофона.
            const SizedBox(height: 16),
            _MicTestPanel(
              l10n: l10n,
              stage: _micStage,
              countdown: _countdown,
              hasResult: _micResult != null,
              onStart: _micStage == _MicStage.recording ||
                      _micStage == _MicStage.processing
                  ? null
                  : _startMicTest,
              note: _isStalioze ? l10n.staliozeMicNote : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// HUD «Что слышит собеседник»: волна + описание исхода + маршрутизация.
class _HudPanel extends StatelessWidget {
  const _HudPanel({
    required this.l10n,
    required this.playing,
    required this.scenario,
    required this.spinningHint,
    required this.routes,
  });

  final SicnorpL10n l10n;
  final bool playing;
  final SicnorpScenario? scenario;
  final String? spinningHint;
  final List<String> routes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hearing, size: 18, color: AppTheme.accent),
              const SizedBox(width: 8),
              Text(
                l10n.hudTitle,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.accent,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Waveform(active: playing),
          const SizedBox(height: 10),
          Text(
            spinningHint ??
                (scenario != null
                    ? '${l10n.sicnorpScenarioName(scenario!)}: '
                        '${l10n.sicnorpScenarioOutcome(scenario!)}'
                    : l10n.hudIdle),
            style: const TextStyle(fontSize: 14, height: 1.4),
          ),
          if (routes.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final line in routes)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.graphic_eq,
                        size: 14, color: Colors.white38),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        line,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Панель авто-суфлёра «Сталиозить»: печатаем — робот зачитывает.
class _StaliozePanel extends StatefulWidget {
  const _StaliozePanel({required this.l10n});

  final SicnorpL10n l10n;

  @override
  State<_StaliozePanel> createState() => _StaliozePanelState();
}

class _StaliozePanelState extends State<_StaliozePanel> {
  final _controller = TextEditingController();
  bool _speaking = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _speaking = true);
    await getIt<DemoAudioEngine>()
        .speakTyped(text, SicnorpL10n.of(context).locale);
    if (mounted) setState(() => _speaking = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            maxLines: 2,
            decoration: InputDecoration(hintText: l10n.staliozeFieldHint),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _speaking ? null : _read,
            icon: Icon(_speaking ? Icons.graphic_eq : Icons.record_voice_over),
            label: Text(l10n.staliozeRead),
          ),
        ],
      ),
    );
  }
}

/// Панель «Живого теста микрофона».
class _MicTestPanel extends StatelessWidget {
  const _MicTestPanel({
    required this.l10n,
    required this.stage,
    required this.countdown,
    required this.hasResult,
    required this.onStart,
    this.note,
  });

  final SicnorpL10n l10n;
  final _MicStage stage;
  final int countdown;
  final bool hasResult;
  final VoidCallback? onStart;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final color = switch (stage) {
      _MicStage.failed => AppTheme.danger,
      _MicStage.recording => AppTheme.danger,
      _ => AppTheme.accent,
    };
    final status = switch (stage) {
      _MicStage.idle => l10n.micTestHint,
      _MicStage.countdown => l10n.micCountdown(countdown),
      _MicStage.recording => l10n.micRecording,
      _MicStage.processing => l10n.micProcessing,
      _MicStage.done => l10n.micListen,
      _MicStage.failed => l10n.micPermission,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.mic, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                l10n.micTestTitle,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(status, style: const TextStyle(fontSize: 13, height: 1.4)),
          if (note != null) ...[
            const SizedBox(height: 6),
            Text(
              note!,
              style: const TextStyle(fontSize: 12, color: Colors.white38),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onStart,
            icon: Icon(stage == _MicStage.recording
                ? Icons.graphic_eq
                : Icons.mic),
            label: Text(
              stage == _MicStage.idle || stage == _MicStage.failed
                  ? l10n.micRecord
                  : l10n.micListen,
            ),
          ),
        ],
      ),
    );
  }
}

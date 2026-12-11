import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../../core/theme.dart';
import '../../sicnorp/ui/sicnorp_wheel.dart';
import '../bloc/call_bloc.dart';

/// Круглая кнопка звонка (стиль Telegram Calls).
class CallRoundButton extends StatelessWidget {
  const CallRoundButton({
    super.key,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.radius = 36,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onPressed;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: FloatingActionButton(
        heroTag: 'call-$icon-$radius',
        backgroundColor: color,
        onPressed: onPressed,
        shape: const CircleBorder(),
        child: Icon(icon, size: radius * 0.8),
      ),
    );
  }
}

Widget _avatarFor(String? name, {double radius = 56}) {
  final initial = (name != null && name.isNotEmpty)
      ? name.substring(name.startsWith('@') ? 1 : 0, 2)
      : '?';
  return CircleAvatar(
    radius: radius,
    backgroundColor: AppTheme.surface,
    child: Text(
      initial.toUpperCase(),
      style: TextStyle(fontSize: radius * 0.6, color: AppTheme.accent),
    ),
  );
}

// ---------------------------------------------------------------------------
/// Экран входящего вызова: три кнопки — «Отклонить», «Сыклонить», «Ответить»
/// (ТЗ, раздел 9).
class IncomingCallScreen extends StatelessWidget {
  const IncomingCallScreen({super.key, required this.state});

  final CallIncoming state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CallBloc>();
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            _avatarFor(state.callerName),
            const SizedBox(height: 24),
            Text(
              state.callerName ?? 'Входящий звонок',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sicnorp вызывает…',
              style: TextStyle(color: Colors.white54, fontSize: 16),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                CallRoundButton(
                  icon: Icons.call_end,
                  color: AppTheme.danger,
                  onPressed: () => bloc.add(const CallDeclined()),
                ),
                CallRoundButton(
                  radius: 44,
                  icon: Icons.casino,
                  color: AppTheme.accent,
                  onPressed: () async {
                    final scenario = await showSicnorpWheelDialog(context);
                    if (scenario != null && context.mounted) {
                      bloc.add(CallSicnorpChosen(scenario));
                    }
                  },
                ),
                CallRoundButton(
                  icon: Icons.call,
                  color: AppTheme.accent,
                  onPressed: () => bloc.add(const CallAccepted()),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Сыклонить', style: TextStyle(color: Colors.white54)),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
/// Экран исходящего вызова. Сценарий 1 «Бесконечный гудок» выглядит
/// для звонящего точно так же — статус sicnorp_ghost не отличим от ringing.
class OutgoingCallScreen extends StatelessWidget {
  const OutgoingCallScreen({super.key, required this.state});

  final CallRingingOutgoing state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CallBloc>();
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            _avatarFor(state.targetName),
            const SizedBox(height: 24),
            Text(
              state.targetName ?? 'Вызываем…',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Вызываем…',
              style: TextStyle(color: Colors.white54, fontSize: 16),
            ),
            const Spacer(),
            CallRoundButton(
              icon: Icons.call_end,
              color: AppTheme.danger,
              onPressed: () => bloc.add(const CallHangupRequested()),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
/// Активный звонок: микрофон и завершение. Аудио собеседника идёт через
/// WebRTC; рендерер держит медиапайплайн живым.
class ActiveCallScreen extends StatefulWidget {
  const ActiveCallScreen({super.key, required this.state});

  final CallActive state;

  @override
  State<ActiveCallScreen> createState() => _ActiveCallScreenState();
}

class _ActiveCallScreenState extends State<ActiveCallScreen> {
  final RTCVideoRenderer _renderer = RTCVideoRenderer();
  late final CallBloc _bloc = context.read<CallBloc>();
  StreamSubscription? _remoteSub;

  @override
  void initState() {
    super.initState();
    _initRenderer();
  }

  Future<void> _initRenderer() async {
    await _renderer.initialize();
    final session = _bloc.signaling;
    if (session != null) {
      final stream = session.remoteStream;
      if (stream != null) {
        _renderer.srcObject = stream;
      }
      _remoteSub = session.remoteStreamEvents.listen((stream) {
        if (mounted) {
          setState(() => _renderer.srcObject = stream);
        }
      });
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _remoteSub?.cancel();
    _renderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CallBloc>();
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Stack(
          children: [
            // Невидимый рендер: аудио WebRTC требует инициализированного
            // медиапайплайна даже без видео.
            Opacity(
              opacity: 0,
              child: SizedBox(
                width: 1,
                height: 1,
                child: RTCVideoView(_renderer),
              ),
            ),
            Column(
              children: [
                const Spacer(),
                _avatarFor(null),
                const SizedBox(height: 24),
                const Text(
                  'Соединение установлено',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.state.muted
                      ? 'Микрофон выключен — собеседник скучает'
                      : 'Говорите, пока не Сыклонили',
                  style: const TextStyle(color: Colors.white54, fontSize: 15),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    CallRoundButton(
                      icon: widget.state.muted
                          ? Icons.mic_off
                          : Icons.mic,
                      color: widget.state.muted
                          ? AppTheme.danger
                          : AppTheme.surface,
                      onPressed: () => bloc.add(const CallMuteToggled()),
                    ),
                    CallRoundButton(
                      icon: Icons.call_end,
                      color: AppTheme.danger,
                      onPressed: () => bloc.add(const CallHangupRequested()),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
/// Сценарий 5 «Социальная рулетка»: ждём дочерний звонок.
class RedirectingScreen extends StatelessWidget {
  const RedirectingScreen({super.key, required this.state});

  final CallRedirecting state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppTheme.wheelAccent),
            const SizedBox(height: 32),
            const Text(
              'Социальная рулетка',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Соединяем со случайным онлайн-незнакомцем приложения…',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
            ),
            const SizedBox(height: 40),
            OutlinedButton(
              onPressed: () =>
                  context.read<CallBloc>().add(const CallHangupRequested()),
              child: const Text('Прекратить эксперимент'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
/// Завершённый звонок: причина, отмазка (сценарий 4) или ошибка.
class CallEndedScreen extends StatelessWidget {
  const CallEndedScreen({super.key, required this.state});

  final CallEnded state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  state.showError ? Icons.error_outline : Icons.call_end,
                  size: 64,
                  color: state.showError ? AppTheme.danger : Colors.white38,
                ),
                const SizedBox(height: 24),
                if (state.message != null)
                  Text(
                    state.message!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                if (state.excuse != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        '«${state.excuse}»',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 16, fontStyle: FontStyle.italic),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () =>
                      context.read<CallBloc>().add(const CallReset()),
                  child: const Text('Понятно'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

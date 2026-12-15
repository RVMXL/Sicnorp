import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/call_flow.dart';
import '../../domain/entities/mock_friend.dart';
import '../../domain/repositories/calls_repository.dart';
import '../services/tone_synth.dart';

/// Симулятор звонков офлайн-демо.
///
/// Точка подмены для форкнувших: реализуйте [CallsRepository] на своём
/// бэкенде (Realtime/WebRTC) и зарегистрируйте её в injection.dart —
/// CallBloc и все экраны продолжат работать без изменений.
///
/// Здесь всё локально: гудки синтезируются [ToneSynth], рингтон крутится
/// в цикле, идёт вибрация (HapticFeedback), а после «Ответить» раз в
/// 8 секунд «говорит» голос мок-актёра.
class MockCallService implements CallsRepository {
  MockCallService();

  final _controller = StreamController<CallFlow>.broadcast();
  CallFlow _current = const CallFlow.idle();

  final AudioPlayer _ringtone = AudioPlayer();
  Timer? _vibration;
  Timer? _calleeTimer;
  bool _ringtonePaused = false;

  /// Голос мок-актёра подставляется снаружи (см. injection.dart):
  /// сервис просит «сказать фразу» раз в 8 секунд активного разговора.
  Future<void> Function()? onCalleeSpeak;

  @override
  Stream<CallFlow> get flow => _controller.stream;

  @override
  CallFlow get current => _current;

  void _emit(CallFlow flow) {
    _current = flow;
    if (!_controller.isClosed) _controller.add(flow);
  }

  @override
  Future<void> simulateIncomingCall(MockFriend from) async {
    await _stopCallee();
    // «Набор» 1.2 секунды, потом абонент берёт трубку — звонит нам.
    _emit(CallFlow.dialing(from));
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (_current.phase != CallPhase.dialing) return;
    await _startRingtone();
    _startVibration();
    _emit(CallFlow.incoming(from));
  }

  Future<void> _startRingtone() async {
    if (_ringtonePaused) return;
    final wav = ToneSynth.ringtoneWav();
    await _ringtone.stop();
    await _ringtone.setReleaseMode(ReleaseMode.loop);
    await _ringtone.play(BytesSource(wav));
  }

  Future<void> _stopRingtone() async {
    await _ringtone.stop();
    _vibration?.cancel();
    _vibration = null;
  }

  void _startVibration() {
    _vibration?.cancel();
    // Короткая-длинная вибрация в такт рингтону (без разрешений:
    // HapticFeedback не требует VIBRATE-права).
    _vibration = Timer.periodic(const Duration(seconds: 3), (_) {
      HapticFeedback.mediumImpact();
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        HapticFeedback.mediumImpact();
      });
    });
    HapticFeedback.mediumImpact();
  }

  @override
  Future<void> accept() async {
    final friend = _current.friend;
    if (friend == null) return;
    await _stopRingtone();
    await _stopCallee();
    _emit(CallFlow.active(friend));
    // Голос мок-актёра «говорит» сразу и потом каждые 8 секунд.
    Future<void>.delayed(const Duration(milliseconds: 400), () {
      onCalleeSpeak?.call();
    });
    _calleeTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      onCalleeSpeak?.call();
    });
  }

  Future<void> _stopCallee() async {
    _calleeTimer?.cancel();
    _calleeTimer = null;
  }

  @override
  Future<void> decline() async {
    final friend = _current.friend;
    await _stopRingtone();
    await _stopCallee();
    if (friend != null) {
      _emit(CallFlow.ended(friend, CallEndReason.declined));
    } else {
      _emit(const CallFlow.idle());
    }
  }

  @override
  Future<void> hangUp() async {
    final friend = _current.friend;
    await _stopRingtone();
    await _stopCallee();
    if (friend != null) {
      _emit(CallFlow.ended(friend, CallEndReason.hangUp));
    } else {
      _emit(const CallFlow.idle());
    }
  }

  @override
  Future<void> reset() =>
      Future<void>.sync(() => _emit(const CallFlow.idle()));

  @override
  Future<void> setRingtonePaused(bool paused) async {
    _ringtonePaused = paused;
    if (paused) {
      await _ringtone.stop();
    } else if (_current.phase == CallPhase.incoming) {
      await _startRingtone();
    }
  }

  @override
  Future<void> dispose() async {
    await _stopRingtone();
    await _stopCallee();
    await _ringtone.dispose();
    await _controller.close();
  }
}

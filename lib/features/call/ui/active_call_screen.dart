import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../../domain/entities/call_flow.dart';
import '../../../l10n/app_l10n.dart';
import '../bloc/call_bloc.dart';
import 'widgets.dart';

/// Активный «разговор» офлайн-демо: голос мок-актёра периодически
/// «говорит» в линию (MockCallService), волна и таймер рисуются здесь.
class ActiveCallScreen extends StatefulWidget {
  const ActiveCallScreen({super.key, required this.flow});

  final CallFlow flow;

  @override
  State<ActiveCallScreen> createState() => _ActiveCallScreenState();
}

class _ActiveCallScreenState extends State<ActiveCallScreen> {
  Timer? _ticker;
  Duration _elapsed = Duration.zero;
  bool _speaking = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsed += const Duration(seconds: 1));
      }
    });
    // Мок-актёр «говорит» в такт: подсвечиваем волну на 2 секунды после
    // каждого запуска голоса сервисом.
    Future<void>.delayed(const Duration(milliseconds: 400), _showSpeaking);
    _periodicSpeaking();
  }

  void _periodicSpeaking() {
    Future<void>.delayed(const Duration(seconds: 8), () {
      if (!mounted) return;
      _showSpeaking();
      _periodicSpeaking();
    });
  }

  Future<void> _showSpeaking() async {
    if (!mounted) return;
    setState(() => _speaking = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _speaking = false);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String get _elapsedText {
    final m = _elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = _elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${_elapsed.inHours > 0 ? '${_elapsed.inHours}:' : ''}$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SicnorpL10n.of(context);
    final friend = widget.flow.friend!;
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              FriendAvatar(
                color: friend.color,
                emoji: friend.emoji,
                radius: 64,
                pulsing: true,
              ),
              const SizedBox(height: 18),
              Text(
                l10n.friendName(friend.id),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$_elapsedText · ${_speaking ? l10n.calleeSpeaking : l10n.activeLabel}',
                style: const TextStyle(fontSize: 15, color: Colors.white70),
              ),
              const SizedBox(height: 26),
              Waveform(active: _speaking, height: 96),
              const SizedBox(height: 12),
              Text(
                l10n.callWasAccepted,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.white38),
              ),
              const Spacer(),
              SizedBox(
                width: 84,
                height: 84,
                child: FloatingActionButton(
                  heroTag: 'hangup',
                  backgroundColor: AppTheme.danger,
                  shape: const CircleBorder(),
                  onPressed: () =>
                      context.read<CallBloc>().add(const CallHangUpRequested()),
                  child: const Icon(Icons.call_end, size: 40),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.endCall,
                style: const TextStyle(fontSize: 13, color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

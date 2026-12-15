import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../../domain/entities/call_flow.dart';
import '../../../domain/entities/chaos_button.dart';
import '../../../l10n/app_l10n.dart';
import '../bloc/call_bloc.dart';
import 'demo_effect_screen.dart';
import 'widgets.dart';

/// Экран входящего вызова офлайн-демо.
///
/// Стандартные «Отклонить» / «Ответить» и «созвездие» из 17 кнопок мема
/// (доп. ТЗ, «Полный пульт хаоса»). Нажатие любой кнопки открывает
/// Симулятор эффекта (Demo Mode) — наглядно показывает, что услышит
/// собеседник.
class IncomingCallScreen extends StatelessWidget {
  const IncomingCallScreen({super.key, required this.flow});

  final CallFlow flow;

  @override
  Widget build(BuildContext context) {
    final l10n = SicnorpL10n.of(context);
    final friend = flow.friend!;
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 16),
              FriendAvatar(
                color: friend.color,
                emoji: friend.emoji,
                radius: 56,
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
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.phone_in_talk,
                      size: 16, color: AppTheme.accent),
                  const SizedBox(width: 6),
                  Text(
                    l10n.incomingCallLabel,
                    style: const TextStyle(fontSize: 15, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                l10n.chaosHint,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.white38),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  child: ChaosConstellation(
                    onButtonPressed: (action) => _openDemo(context, action),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CallAction(
                    label: l10n.decline,
                    color: AppTheme.danger,
                    icon: Icons.call_end,
                    onTap: () =>
                        context.read<CallBloc>().add(const CallDeclined()),
                  ),
                  _CallAction(
                    label: l10n.accept,
                    color: AppTheme.accent,
                    icon: Icons.call,
                    onTap: () =>
                        context.read<CallBloc>().add(const CallAccepted()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDemo(BuildContext context, ChaosAction action) {
    final friend = flow.friend!;
    // Рингтон глушим, пока открыта демонстрация эффекта, и возобновляем
    // после закрытия (включая системный жест «назад»).
    final bloc = context.read<CallBloc>();
    bloc.pauseRingtone();
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => DemoEffectScreen(friend: friend, action: action),
          ),
        )
        .whenComplete(() => bloc.resumeRingtone());
  }
}

class _CallAction extends StatelessWidget {
  const _CallAction({
    required this.label,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 74,
          height: 74,
          child: FloatingActionButton(
            heroTag: 'call-action-$label',
            backgroundColor: color,
            shape: const CircleBorder(),
            onPressed: onTap,
            child: Icon(icon, size: 34),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.white70)),
      ],
    );
  }
}

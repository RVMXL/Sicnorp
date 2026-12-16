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
/// Верх — аватар и имя звонящего. Вся нижняя часть — «созвездие» пульта
/// хаоса по референсу «пример кнопок»: стандартные «Отклонить» (сверху)
/// и «Принять» стоят в одном кластере с 17 кнопками мема, «Оротить» —
/// серое кольцо в центре, у каждой кнопки подпись. Нажатие любой кнопки
/// мема открывает Симулятор эффекта (Demo Mode).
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Column(
            children: [
              FriendAvatar(
                color: friend.color,
                emoji: friend.emoji,
                radius: 46,
                pulsing: true,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.friendName(friend.id),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.phone_in_talk,
                      size: 15, color: AppTheme.accent),
                  const SizedBox(width: 6),
                  Text(
                    l10n.incomingCallLabel,
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                l10n.chaosHint,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Colors.white38),
              ),
              // Вся пультовая — внизу ровной сеткой рядов: полотно
              // масштабируется под свободное место целиком, без скролла.
              // Сетка рассчитана на высоту 620; на высоких телефонах
              // полотну отдаётся больше места (до 700) без пустых полей.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final height =
                        constraints.maxHeight.clamp(620.0, 700.0).toDouble();
                    return Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: CallConstellation(
                          height: height,
                          onButtonPressed: (action) =>
                              _openDemo(context, action),
                          onAccept: () => context
                              .read<CallBloc>()
                              .add(const CallAccepted()),
                          onDecline: () => context
                              .read<CallBloc>()
                              .add(const CallDeclined()),
                        ),
                      ),
                    );
                  },
                ),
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

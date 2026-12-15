import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../../domain/entities/call_flow.dart';
import '../../../l10n/app_l10n.dart';
import '../bloc/call_bloc.dart';

/// Экран «Разговор окончен»: короткий итог + назад к списку друзей.
class CallEndedScreen extends StatelessWidget {
  const CallEndedScreen({super.key, required this.flow});

  final CallFlow flow;

  @override
  Widget build(BuildContext context) {
    final l10n = SicnorpL10n.of(context);
    final friend = flow.friend;
    final reasonLine = switch (flow.endReason) {
      CallEndReason.declined =>
        l10n.decline.toLowerCase(),
      CallEndReason.neverAnswered => l10n.incomingCallLabel.toLowerCase(),
      CallEndReason.hangUp => l10n.endCall.toLowerCase(),
      null => l10n.callEndedTitle.toLowerCase(),
    };
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.danger.withValues(alpha: 0.15),
                  ),
                  child: const Icon(
                    Icons.call_end,
                    size: 48,
                    color: AppTheme.danger,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  l10n.callEndedTitle,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (friend != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.friendName(friend.id)} · $reasonLine',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white54,
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                OutlinedButton(
                  onPressed: () =>
                      context.read<CallBloc>().add(const CallReset()),
                  child: Text(l10n.backToFriends),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

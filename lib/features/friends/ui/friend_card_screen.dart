import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../../domain/entities/mock_friend.dart';
import '../../../l10n/app_l10n.dart';
import '../../call/bloc/call_bloc.dart';
import '../../call/ui/widgets.dart';

/// Карточка мок-контакта с заметной кнопкой «Позвони мне».
class FriendCardScreen extends StatelessWidget {
  const FriendCardScreen({super.key, required this.friend});

  final MockFriend friend;

  @override
  Widget build(BuildContext context) {
    final l10n = SicnorpL10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.friendName(friend.id))),
      body: Padding(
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
            const SizedBox(height: 20),
            Text(
              l10n.friendName(friend.id),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${friend.nickname} · ${l10n.statusOnline}',
              style: const TextStyle(fontSize: 14, color: Colors.white54),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.friendBio(friend.id),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, height: 1.4),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.demoContactNote,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.accent.withValues(alpha: 0.8),
              ),
            ),
            const Spacer(),
            ElevatedButton.icon(
              onPressed: () {
                // Жмём кнопку — контакт «звонит нам»: карта закрывается,
                // экран входящего вызова подменяется поверх списка.
                context
                    .read<CallBloc>()
                    .add(CallSimulateRequested(friend));
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.call),
              label: Text(
                l10n.friendCardCallMe,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

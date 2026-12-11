import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../core/deep_link.dart';
import '../../../core/theme.dart';
import '../../../domain/entities/friendship.dart';
import '../../../domain/entities/profile.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/ui/account_sheet.dart';
import '../../call/bloc/call_bloc.dart';
import '../../sicnorp/ui/sicnorp_wheel.dart';
import '../bloc/friends_bloc.dart';
import 'add_friend_sheet.dart';

/// Экран друзей (ТЗ, раздел 9): список, заявки, свой инвайт,
/// кнопка «Тест рулетки».
class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Друзья'),
        actions: [
          IconButton(
            tooltip: 'Аккаунт',
            icon: const Icon(Icons.account_circle),
            onPressed: () => showAccountSheet(context,
                auth: GetIt.I<AuthRepository>()),
          ),
          IconButton(
            tooltip: 'Тест рулетки',
            icon: const Icon(Icons.casino),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TestWheelScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-friend',
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Добавить'),
        onPressed: () => showAddFriendSheet(context),
      ),
      body: BlocConsumer<FriendsBloc, FriendsState>(
        listener: (context, state) {
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.error!)),
            );
            context
                .read<FriendsBloc>()
                .add(const FriendsErrorShown());
          }
        },
        builder: (context, state) {
          if (state.busy && state.friends.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              _InviteCard(profile: state.profile),
              const SizedBox(height: 8),
              const _RouletteCard(),
              if (state.requests.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Заявки в друзья',
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
                for (final request in state.requests)
                  _RequestTile(
                    friendship: request,
                    profile: state.profiles[request.requesterId],
                  ),
              ],
              const SizedBox(height: 16),
              Text(
                'Друзья (${state.friends.length})',
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const SizedBox(height: 8),
              if (state.friends.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Пока никого. Добавьте друга — и Сыклоньте его первым.',
                    style: TextStyle(color: Colors.white38),
                  ),
                ),
              for (final friend in state.friends)
                _FriendTile(
                  profile: friend,
                  onCall: () =>
                      context.read<CallBloc>().add(CallOutgoingRequested(friend)),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '@${profile.nickname}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Инвайт: ${SicnorpLinks.inviteLink(profile.inviteToken)}',
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Скопировать ссылку-приглашение',
              icon: const Icon(Icons.copy, color: AppTheme.accent),
              onPressed: () {
                final link = SicnorpLinks.inviteLink(profile.inviteToken);
                Clipboard.setData(ClipboardData(text: link));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ссылка-приглашение скопирована')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Готовность к «Социальной рулетке» (сценарий 5): включая тумблер,
/// профиль попадает в пул roulette_pool — случайные незнакомцы смогут
/// дозвониться до вас, когда друзья Сыклонят звонок.
class _RouletteCard extends StatelessWidget {
  const _RouletteCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, authState) {
          final profile =
              authState is Authenticated ? authState.profile : null;
          final ready = profile?.readyForRoulette ?? false;
          return SwitchListTile(
            value: ready,
            onChanged: profile == null
                ? null
                : (value) => context
                    .read<AuthBloc>()
                    .add(AuthRouletteReadyChanged(value)),
            activeColor: AppTheme.accent,
            title: const Text('Готов к социальной рулетке'),
            subtitle: const Text(
              'Незнакомцы смогут дозвониться до вас, когда друзья Сыклонят',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          );
        },
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  const _FriendTile({required this.profile, required this.onCall});

  final Profile profile;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.background,
          child: Text(
            profile.nickname.isEmpty ? '?' : profile.nickname[0].toUpperCase(),
            style: const TextStyle(color: AppTheme.accent),
          ),
        ),
        title: Text('@${profile.nickname}'),
        subtitle: Text(
          profile.isOnline ? 'в сети' : 'не в сети',
          style: TextStyle(
            color: profile.isOnline ? AppTheme.accent : Colors.white38,
            fontSize: 13,
          ),
        ),
        trailing: IconButton(
          tooltip: 'Позвонить',
          icon: const Icon(Icons.call, color: AppTheme.accent),
          onPressed: onCall,
        ),
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  const _RequestTile({required this.friendship, required this.profile});

  final Friendship friendship;
  final Profile? profile;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<FriendsBloc>();
    final name = profile == null ? 'Пользователь' : '@${profile!.nickname}';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppTheme.background,
          child: Icon(Icons.person_outline, color: AppTheme.wheelAccent),
        ),
        title: Text(name),
        subtitle: const Text(
          'хочет дружить',
          style: TextStyle(color: Colors.white54, fontSize: 13),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Принять',
              icon: const Icon(Icons.check, color: AppTheme.accent),
              onPressed: () => bloc.add(RequestAccepted(friendship.id)),
            ),
            IconButton(
              tooltip: 'Отклонить',
              icon: const Icon(Icons.close, color: AppTheme.danger),
              onPressed: () => bloc.add(RequestDeclined(friendship.id)),
            ),
          ],
        ),
      ),
    );
  }
}

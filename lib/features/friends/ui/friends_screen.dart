import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../../domain/entities/mock_friend.dart';
import '../../../domain/repositories/friends_repository.dart';
import '../../../l10n/app_l10n.dart';
import '../../call/ui/widgets.dart';
import '../../../injection.dart';
import 'friend_card_screen.dart';

/// Главный экран офлайн-демо: список мок-контактов.
///
/// Пользователь попадает сюда сразу после запуска — никакой регистрации
/// и входа в демо нет.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  late Future<List<MockFriend>> _friends;

  @override
  void initState() {
    super.initState();
    _friends = getIt<FriendsRepository>().loadFriends();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SicnorpL10n.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(l10n.friendsTitle),
            Text(
              l10n.appTagline,
              style: const TextStyle(fontSize: 11, color: Colors.white54),
            ),
          ],
        ),
        actions: const [_LanguageMenu()],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.accent.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    l10n.demoBadge,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.accent,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.demoBanner,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<MockFriend>>(
              future: _friends,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: snapshot.data!.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final friend = snapshot.data![index];
                    return _FriendTile(
                      friend: friend,
                      onTap: () => _openFriend(context, friend),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openFriend(BuildContext context, MockFriend friend) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FriendCardScreen(friend: friend),
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  const _FriendTile({required this.friend, required this.onTap});

  final MockFriend friend;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = SicnorpL10n.of(context);
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: FriendAvatar(
          color: friend.color,
          emoji: friend.emoji,
          radius: 26,
        ),
        title: Text(
          l10n.friendName(friend.id),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        subtitle: Text(
          '${friend.nickname} · ${l10n.statusOnline}',
          style: const TextStyle(fontSize: 13, color: Colors.white54),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.white38),
      ),
    );
  }
}

/// Переключатель языка (RU / EN / как в системе).
class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<LocaleCubit>();
    final l10n = SicnorpL10n.of(context);
    return PopupMenuButton<AppLocale?>(
      tooltip: l10n.languageTooltip,
      icon: Text(
        cubit.state == null
            ? 'AUTO'
            : cubit.state == AppLocale.ru
                ? 'RU'
                : 'EN',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: AppTheme.accent,
        ),
      ),
      onSelected: cubit.set,
      itemBuilder: (_) => [
        PopupMenuItem(
          value: null,
          child: Text(l10n.systemLocaleOption),
        ),
        const PopupMenuItem(value: AppLocale.ru, child: Text('Русский')),
        const PopupMenuItem(value: AppLocale.en, child: Text('English')),
      ],
    );
  }
}

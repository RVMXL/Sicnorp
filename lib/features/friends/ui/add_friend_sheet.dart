import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../bloc/friends_bloc.dart';

/// Нижний лист добавления друга: @никнейм или ссылка-приглашение.
/// (Номер телефона скрыт — так номеру негде утечь.)
Future<void> showAddFriendSheet(BuildContext context) {
  FriendAddMode mode = FriendAddMode.nickname;
  final controller = TextEditingController();

  String labelFor(FriendAddMode mode) {
    switch (mode) {
      case FriendAddMode.nickname:
        return 'Никнейм, например @sicnorp_master';
      case FriendAddMode.inviteToken:
        return 'Инвайт-токен, например AB12CD34';
    }
  }

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.surface,
    isScrollControlled: true,
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          24 + MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: StatefulBuilder(
          builder: (sheetContext, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Добавить друга',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final m in FriendAddMode.values)
                      ChoiceChip(
                        label: Text(
                          switch (m) {
                            FriendAddMode.nickname => '@Ник',
                            FriendAddMode.inviteToken => 'Инвайт',
                          },
                        ),
                        selected: mode == m,
                        onSelected: (_) => setState(() => mode = m),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  decoration: InputDecoration(hintText: labelFor(mode)),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Отправить заявку'),
                  onPressed: () {
                    final value = controller.text.trim();
                    if (value.isEmpty) return;
                    context.read<FriendsBloc>().add(FriendAdded(mode, value));
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ],
            );
          },
        ),
      );
    },
  );
}

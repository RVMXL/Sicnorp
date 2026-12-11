import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../bloc/friends_bloc.dart';

/// Нижний лист добавления друга: все 3 способа из ТЗ, раздел 5 —
/// @никнейм, телефон (по хэшу), инвайт-токен.
Future<void> showAddFriendSheet(BuildContext context) {
  FriendAddMode mode = FriendAddMode.username;
  final controller = TextEditingController();

  String labelFor(FriendAddMode mode) {
    switch (mode) {
      case FriendAddMode.username:
        return 'Никнейм, например @siknorp_master';
      case FriendAddMode.phoneHash:
        return 'Телефон, например +79001234567';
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
                            FriendAddMode.username => '@Ник',
                            FriendAddMode.phoneHash => 'Телефон',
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

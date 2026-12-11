import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../../domain/entities/profile.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../bloc/auth_bloc.dart';
import '../../friends/bloc/friends_bloc.dart' as friends;

/// Лист «Аккаунт»: @никнейм (можно сменить), привязка почты для
/// восстановления аккаунта, выход.
Future<void> showAccountSheet(
  BuildContext context, {
  required AuthRepository auth,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.surface,
    isScrollControlled: true,
    builder: (sheetContext) {
      final authState = sheetContext.read<AuthBloc>().state;
      final profile = authState is Authenticated ? authState.profile : null;
      if (profile == null) return const SizedBox.shrink();
      return AccountSheet(auth: auth, profile: profile);
    },
  );
}

class AccountSheet extends StatefulWidget {
  const AccountSheet({super.key, required this.auth, required this.profile});

  final AuthRepository auth;
  final Profile profile;

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  late final TextEditingController _nickname =
      TextEditingController(text: widget.profile.nickname);
  final TextEditingController _email = TextEditingController();
  bool _busy = false;
  String? _message;
  String? _error;
  bool _emailSaved = false;

  @override
  void dispose() {
    _nickname.dispose();
    _email.dispose();
    super.dispose();
  }

  String _cleanError(Object e) => e
      .toString()
      .replaceFirst(RegExp(r'^(PostgrestException|StateError|Exception):\s*'), '');

  Future<void> _saveNickname() async {
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      final updated = await widget.auth.updateNickname(_nickname.text.trim());
      if (!mounted) return;
      context.read<AuthBloc>().add(AuthProfileUpdated(updated));
      context
          .read<friends.FriendsBloc>()
          .add(friends.FriendsProfileUpdated(updated));
      setState(() {
        _busy = false;
        _message = 'Никнейм обновлён: @${updated.nickname}';
      });
    } catch (e) {
      setState(() {
        _busy = false;
        _error = _cleanError(e);
      });
    }
  }

  Future<void> _attachEmail() async {
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      await widget.auth.attachRecoveryEmail(_email.text.trim());
      if (!mounted) return;
      setState(() {
        _busy = false;
        _emailSaved = true;
        _message = 'Почта привязана: аккаунт можно восстановить '
            'по коду из письма.';
      });
    } catch (e) {
      setState(() {
        _busy = false;
        _error = _cleanError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Аккаунт',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Номер телефона виден только серверу. Друзья находят тебя '
              'по @нику, почта — только для восстановления.',
              style: TextStyle(color: Colors.white38, fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nickname,
              decoration: const InputDecoration(
                labelText: '@Никнейм',
                hintText: '3–20 символов: латиница, цифры, «_»',
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Сохранить никнейм'),
              onPressed: _busy ? null : _saveNickname,
            ),
            const Divider(height: 32),
            Text(
              _emailSaved
                  ? 'Почта привязана — код восстановления уйдёт на неё.'
                  : 'Почта для восстановления (необязательно):',
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Почта',
                hintText: 'example@mail.ru',
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.mark_email_unread),
              label: const Text('Привязать почту'),
              onPressed: _busy || _emailSaved ? null : _attachEmail,
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(
                _message!,
                style: const TextStyle(color: AppTheme.accent),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
            const Divider(height: 32),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Выйти из аккаунта'),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.read<AuthBloc>().add(const AuthSignOutRequested());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

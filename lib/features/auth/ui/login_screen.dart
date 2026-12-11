import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme.dart';
import '../bloc/auth_bloc.dart';

/// Экран входа Sicnorp.
///
/// Три режима:
///  1. Регистрация — аккаунт создаётся автоматически по номеру телефона;
///     номер стараемся подставить с симки, ник пользователь придумывает.
///  2. Вход по @нику — с нового устройства; код подтверждения придёт в
///     приложение на устройстве, где аккаунт уже залогинен (симка).
///  3. Вход по почте — восстановление, если почта привязана к аккаунту.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _sim = MethodChannel('sicnorp/sim');

  final _phone = TextEditingController();
  final _nickname = TextEditingController();
  final _displayName = TextEditingController();
  final _loginNickname = TextEditingController();
  final _loginCode = TextEditingController();
  final _recoveryEmail = TextEditingController();
  final _recoveryCode = TextEditingController();

  _Mode _mode = _Mode.register;
  bool _simRequested = false;

  @override
  void initState() {
    super.initState();
    _tryPrefillPhone();
  }

  /// Пробуем подставить номер с симки: READ_PHONE_STATE, затем
  /// платформенный канал (getLine1Number). Не получилось — ввод вручную.
  Future<void> _tryPrefillPhone() async {
    if (_simRequested || !Platform.isAndroid) return;
    _simRequested = true;
    try {
      final status = await Permission.phone.request();
      if (!status.isGranted) return;
      final number = await _sim.invokeMethod<String>('line1Number');
      if (number == null || number.trim().isEmpty) return;
      final digits = number.trim().replaceAll(RegExp(r'[^\d+]'), '');
      if (digits.length < 8) return;
      setState(() {
        _phone.text = digits.startsWith('+') ? digits : '+$digits';
      });
    } catch (_) {
      // Симки нет или номер не читается — ввод вручную.
    }
  }

  void _submit() {
    final bloc = context.read<AuthBloc>();
    switch (_mode) {
      case _Mode.register:
        bloc.add(AuthRegisterRequested(
          phone: _phone.text.trim(),
          nickname: _nickname.text.trim(),
          displayName: _displayName.text.trim(),
          deviceName: _deviceName(),
        ));
        break;
      case _Mode.byNickname:
        bloc.add(AuthLoginByNicknameRequested(
          nickname: _loginNickname.text.trim(),
          deviceName: _deviceName(),
        ));
        break;
      case _Mode.recovery:
        bloc.add(AuthRecoveryEmailRequested(_recoveryEmail.text.trim()));
        break;
    }
  }

  /// «Устройство аккаунта» в диалоге кода должно быть узнаваемым:
  /// берём модель телефона, иначе просто «Телефон».
  String _deviceName() {
    try {
      final name = Platform.localHostname;
      if (name.trim().isNotEmpty && name != 'localhost') return name.trim();
    } catch (_) {}
    return 'Телефон';
  }

  @override
  void dispose() {
    _phone.dispose();
    _nickname.dispose();
    _displayName.dispose();
    _loginNickname.dispose();
    _loginCode.dispose();
    _recoveryEmail.dispose();
    _recoveryCode.dispose();
    super.dispose();
  }

  void _showError(String? error) {
    if (error == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is Unauthenticated && state.error != null) {
            _showError(state.error);
          }
          if (state is AuthAwaitingLoginCode && state.error != null) {
            _showError(state.error);
          }
        },
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  if (state is AuthAwaitingLoginCode) {
                    return _codeCard(context, state);
                  }
                  if (state is AuthAwaitingEmailCode) {
                    return _recoveryCard(context, state);
                  }
                  return _mainCard(context, state);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------- главная

  Widget _mainCard(BuildContext context, AuthState state) {
    final loading = state is AuthLoading;
    return Column(
      children: [
        const Icon(
          Icons.casino,
          size: 64,
          color: AppTheme.accent,
        ),
        const SizedBox(height: 16),
        const Text(
          'Sicnorp',
          style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Звонки, которые можно Сыклонить',
          style: TextStyle(color: Colors.white54),
        ),
        const SizedBox(height: 24),
        SegmentedButton<_Mode>(
          segments: const [
            ButtonSegment(
              value: _Mode.register,
              icon: Icon(Icons.person_add_alt_1),
              label: Text('Создать'),
            ),
            ButtonSegment(
              value: _Mode.byNickname,
              icon: Icon(Icons.alternate_email),
              label: Text('По @нику'),
            ),
            ButtonSegment(
              value: _Mode.recovery,
              icon: Icon(Icons.mark_email_unread),
              label: Text('Почта'),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (modes) => setState(() => _mode = modes.first),
        ),
        const SizedBox(height: 24),
        switch (_mode) {
          _Mode.register => _registerFields(),
          _Mode.byNickname => _nicknameFields(),
          _Mode.recovery => _recoveryFields(),
        },
        const SizedBox(height: 20),
        if (loading)
          const SizedBox(
            height: 52,
            child: Center(child: CircularProgressIndicator()),
          )
        else
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submit,
              child: Text(switch (_mode) {
                _Mode.register => 'Создать аккаунт по номеру',
                _Mode.byNickname => 'Отправить код на устройство аккаунта',
                _Mode.recovery => 'Отправить код на почту',
              }),
            ),
          ),
        if (_mode == _Mode.register) ...[
          const SizedBox(height: 12),
          const Text(
            'Номер видно только серверу: друзья найдут тебя по @нику.',
            style: TextStyle(color: Colors.white38, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
        if (_mode == _Mode.recovery) ...[
          const SizedBox(height: 12),
          const Text(
            'Почта нужна только для восстановления аккаунта. '
            'Вход по ней = одноразовый код из письма.',
            style: TextStyle(color: Colors.white38, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _registerFields() {
    return Column(
      children: [
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))],
          decoration: const InputDecoration(
            hintText: 'Номер телефона, например +79001234567',
            labelText: 'Телефон (с симки — подставится сам)',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nickname,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_]')),
          ],
          decoration: const InputDecoration(
            hintText: 'Никнейм, например sicnorp_master',
            labelText: '@Никнейм (по нему тебя найдут)',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _displayName,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Имя (необязательно)',
            labelText: 'Имя для друзей',
          ),
        ),
      ],
    );
  }

  Widget _nicknameFields() {
    return Column(
      children: [
        TextField(
          controller: _loginNickname,
          decoration: const InputDecoration(
            hintText: 'Никнейм аккаунта, например @sicnorp_master',
            labelText: '@Никнейм',
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'На устройство, где аккаунт уже залогинен, придёт код.\n'
          'Введите его здесь, когда увидите.',
          style: TextStyle(color: Colors.white38, fontSize: 12),
        ),
      ],
    );
  }

  Widget _recoveryFields() {
    return Column(
      children: [
        TextField(
          controller: _recoveryEmail,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            hintText: 'Почта, привязанная к аккаунту',
            labelText: 'Почта',
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------- код по @нику

  Widget _codeCard(BuildContext context, AuthAwaitingLoginCode state) {
    return Column(
      children: [
        const Icon(Icons.smartphone, size: 56, color: AppTheme.accent),
        const SizedBox(height: 12),
        const Text(
          'Код отправлен',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Посмотрите код в приложении Sicnorp на устройстве, где аккаунт '
          '@${state.nickname} уже залогинен (там, где вставлена симка).',
          style: const TextStyle(color: Colors.white54),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _loginCode,
          keyboardType: TextInputType.number,
          maxLength: 6,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, letterSpacing: 8),
          decoration: const InputDecoration(
            hintText: '000000',
            counterText: '',
          ),
        ),
        if (state.error != null) ...[
          const SizedBox(height: 8),
          Text(
            state.error!,
            style: const TextStyle(color: Colors.redAccent),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => context.read<AuthBloc>().add(AuthConfirmLoginCode(
                  nickname: state.nickname,
                  code: _loginCode.text.trim(),
                  deviceName: state.deviceName,
                )),
            child: const Text('Войти'),
          ),
        ),
        TextButton(
          onPressed: () =>
              context.read<AuthBloc>().add(AuthLoginByNicknameRequested(
                    nickname: state.nickname,
                    deviceName: state.deviceName,
                  )),
          child: const Text('Отправить код ещё раз'),
        ),
        TextButton(
          onPressed: () => setState(() {
            _mode = _Mode.byNickname;
            _loginCode.clear();
          }),
          child: const Text('Назад'),
        ),
      ],
    );
  }

  // ------------------------------------------------------------- почта

  Widget _recoveryCard(BuildContext context, AuthAwaitingEmailCode state) {
    return Column(
      children: [
        const Icon(Icons.mark_email_unread, size: 56, color: AppTheme.accent),
        const SizedBox(height: 12),
        const Text(
          'Код на почте',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Мы отправили одноразовый код на ${state.email}.',
          style: const TextStyle(color: Colors.white54),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _recoveryCode,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'Код из письма'),
        ),
        if (state.error != null) ...[
          const SizedBox(height: 8),
          Text(
            state.error!,
            style: const TextStyle(color: Colors.redAccent),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => context
                .read<AuthBloc>()
                .add(AuthRecoveryEmailVerified(
                  email: state.email,
                  code: _recoveryCode.text.trim(),
                )),
            child: const Text('Войти'),
          ),
        ),
        TextButton(
          onPressed: () => setState(() {
            _mode = _Mode.recovery;
            _recoveryCode.clear();
          }),
          child: const Text('Назад'),
        ),
      ],
    );
  }
}

enum _Mode { register, byNickname, recovery }

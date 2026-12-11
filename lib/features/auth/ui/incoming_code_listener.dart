import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../domain/repositories/auth_repository.dart';

/// Показ кодов входа на устройстве аккаунта (устройство с симкой).
///
/// Когда кто-то запрашивает вход по @нику с нового устройства, сервер
/// создаёт строку в sicnorp_login_codes, и она прилетает сюда по
/// Supabase Realtime. Если приложение было закрыто, непросмотренные
/// коды добираем запросом при старте. Пользователь видит код и
/// диктует его на новом устройстве (или новый код не нужен — просто
/// закрывает окно).
class IncomingCodeListener extends StatefulWidget {
  const IncomingCodeListener({
    super.key,
    required this.auth,
    required this.child,
  });

  final AuthRepository auth;
  final Widget child;

  @override
  State<IncomingCodeListener> createState() => _IncomingCodeListenerState();
}

class _IncomingCodeListenerState extends State<IncomingCodeListener> {
  StreamSubscription<IncomingLoginCode>? _sub;
  final Set<String> _shown = {};

  @override
  void initState() {
    super.initState();
    _drainPending();
    _sub = widget.auth.watchIncomingLoginCodes().listen(_show);
  }

  /// Коды, пришедшие, пока приложение было закрыто.
  Future<void> _drainPending() async {
    try {
      final codes = await widget.auth.pendingLoginCodes();
      for (final code in codes) {
        _show(code);
      }
    } catch (_) {
      // Сеть может отвалиться — следующий код придёт по Realtime.
    }
  }

  void _show(IncomingLoginCode code) {
    if (_shown.contains(code.id) || code.isExpired) return;
    _shown.add(code.id);
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Вход в ваш аккаунт'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Кто-то входит по @нику с устройства «${code.deviceName}».',
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                code.code,
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 8,
                  color: AppTheme.accent,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Введите этот код на новом устройстве, чтобы подтвердить '
              'вход. Если это не вы — просто закройте окно: код умрёт '
              'через 5 минут.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Понятно'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

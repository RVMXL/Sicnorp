import 'package:flutter/material.dart';

import '../../../core/backend_config.dart';
import '../../../core/theme.dart';

typedef OnConfigured = Future<void> Function(BackendConfig config);

/// Экран настройки Supabase.
///
/// Показывается, когда приложение собрано без --dart-define (CI-билд без
/// секретов): вместо молча падающих запросов пользователь один раз вводит
/// URL и anon key своего проекта Supabase. Значения проверяются запросом
/// к /auth/v1/health и сохраняются на устройстве; после сохранения
/// приложение перезапускается с новым конфигом.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.onConfigured});

  final OnConfigured onConfigured;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _url = TextEditingController();
  final _anonKey = TextEditingController();
  bool _obscure = true;
  bool _checking = false;
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    _anonKey.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _checking = true;
      _error = null;
    });

    final url = _url.text.trim();
    final key = _anonKey.text.trim();

    final probeError = await BackendConfig.probe(url, key);
    if (!mounted) return;
    if (probeError != null) {
      setState(() {
        _checking = false;
        _error = probeError;
      });
      return;
    }

    final config = BackendConfig(
      url: url,
      anonKey: key,
      fromDeviceStorage: true,
    );
    await config.save();
    if (!mounted) return;
    await widget.onConfigured(config);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.dns, size: 64, color: AppTheme.accent),
                const SizedBox(height: 16),
                const Text(
                  'Настройка Supabase',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Эта сборка не знает адрес сервера. Один раз укажите свой '
                  'проект — и данные сохранятся на устройстве.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, height: 1.4),
                ),
                const SizedBox(height: 24),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '1. Создайте проект на supabase.com.\n'
                    '2. SQL Editor → выполните файлы из папки '
                    'supabase/migrations по порядку (0001, 0002, 0003).\n'
                    '3. Settings → API: скопируйте Project URL и '
                    'anon public key.',
                    style: TextStyle(color: Colors.white38, height: 1.5),
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  enabled: !_checking,
                  decoration: const InputDecoration(
                    hintText: 'https://ваш-проект.supabase.co',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _anonKey,
                  autocorrect: false,
                  obscureText: _obscure,
                  enabled: !_checking,
                  decoration: InputDecoration(
                    hintText: 'anon public key (eyJhbG… или sb_publishable…)',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ],
                const SizedBox(height: 24),
                if (_checking)
                  const SizedBox(
                    height: 52,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  ElevatedButton(
                    onPressed: _save,
                    child: const Text('Проверить и сохранить'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

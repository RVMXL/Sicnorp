import 'package:flutter_test/flutter_test.dart';

import 'package:sicnorp/core/app_config.dart';
import 'package:sicnorp/core/backend_config.dart';

/// Проверки экрана настройки Supabase (появился в v0.2.0: сборки без
/// --dart-define не должны молча падать на каждом запросе).
///
/// С v0.3.1 реальная конфигурация НЕ хранится в репозитории (правило
/// free-tier: никаких ключей в файлах кода). Она попадает в сборку через
/// `--dart-define-from-file=.env` (CI берёт значения из секретов,
/// локально — из скопированного `.env.example`). В тестовой сборке без
/// .env конфигурация обязана считаться незаданной — тогда приложение
/// честно показывает экран настройки вместо молчаливых ошибок сети.
void main() {
  group('BackendConfig.validate', () {
    test('пустой URL — ошибка', () {
      expect(BackendConfig.validate('', 'k' * 40), isNotNull);
    });

    test('не-https или мусор в URL — ошибка', () {
      expect(BackendConfig.validate('my-project.supabase.co', 'k' * 40),
          isNotNull);
      expect(BackendConfig.validate('http://example.com', 'k' * 40), isNotNull);
      expect(BackendConfig.validate('not a url', 'k' * 40), isNotNull);
    });

    test('корректный URL и ключ — ошибок нет', () {
      expect(BackendConfig.validate('https://xyz.supabase.co', 'e' * 40),
          isNull);
      expect(
        BackendConfig.validate(
          'https://xyz.supabase.co',
          'sb_publishable_0123456789abcdefghijklmnopqrstuv',
        ),
        isNull,
      );
    });

    test('пустой или короткий ключ — ошибка', () {
      expect(BackendConfig.validate('https://xyz.supabase.co', ''), isNotNull);
      expect(
          BackendConfig.validate('https://xyz.supabase.co', 'short'), isNotNull);
    });
  });

  group('AppConfig.configuredWith', () {
    test('заглушки и пустота — конфигурация не задана', () {
      expect(
        AppConfig.configuredWith(
            AppConfig.placeholderUrl, AppConfig.placeholderAnonKey),
        isFalse,
      );
      expect(AppConfig.configuredWith('', 'k' * 40), isFalse);
      expect(AppConfig.configuredWith('https://xyz.supabase.co', ''), isFalse);
    });

    test('настоящие значения — конфигурация задана', () {
      expect(
        AppConfig.configuredWith('https://xyz.supabase.co', 'k' * 40),
        isTrue,
      );
    });
  });

  group('AppConfig.isConfigured (тестовая сборка без .env)', () {
    test('без .env конфигурация не считается заданной', () {
      expect(AppConfig.isConfigured, isFalse);
    });
  });
}

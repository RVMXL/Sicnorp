import 'package:flutter_test/flutter_test.dart';

import 'package:sicnorp/core/app_config.dart';
import 'package:sicnorp/core/backend_config.dart';

/// Проверки экрана настройки Supabase (появился в v0.2.0: сборки без
/// --dart-define не должны молча падать на каждом запросе).
///
/// С v0.2.2 реальная конфигурация проекта зашита в код как default
/// значения (см. AppConfig), поэтому в тестовой сборке без dart-define
/// isConfigured обязан быть true — это гарантия, что «из коробки»
/// работает авторизация. Заглушки больше не используются по умолчанию.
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

  group('AppConfig.isConfigured', () {
    test('в сборке без dart-define конфигурация зашита в код (v0.2.2)', () {
      expect(AppConfig.isConfigured, isTrue);
    });

    test('зашитые значения — не заглушки', () {
      expect(AppConfig.supabaseUrl, isNot(contains('YOUR-PROJECT')));
      expect(AppConfig.supabaseAnonKey, isNot('YOUR-ANON-KEY'));
      expect(AppConfig.supabaseUrl, startsWith('https://'));
      expect(AppConfig.supabaseAnonKey.length, greaterThanOrEqualTo(40));
    });
  });
}

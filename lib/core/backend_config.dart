import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_config.dart';

/// Конфигурация Supabase в рантайме.
///
/// Приложение можно собрать вообще без --dart-define (сборка в CI без
/// секретов). Тогда значения из [AppConfig] — заглушки, и вместо молча
/// падающих запросов показывается экран настройки, где пользователь
/// вводит URL и anon key своего проекта Supabase; значения проверяются
/// запросом к /auth/v1/health и сохраняются на устройстве.
class BackendConfig {
  const BackendConfig({
    required this.url,
    required this.anonKey,
    required this.fromDeviceStorage,
  });

  static const _urlKey = 'supabase_url';
  static const _anonKeyKey = 'supabase_anon_key';

  final String url;
  final String anonKey;

  /// Значения сохранены в настройках устройства (экран настройки).
  final bool fromDeviceStorage;

  /// true — конфигурации нет ни в сборке, ни на устройстве: показываем
  /// экран настройки вместо экрана входа.
  bool get needsSetup => !fromDeviceStorage && !AppConfig.isConfigured;

  /// Загружает конфигурацию. Приоритет: настоящие значения из
  /// --dart-define, затем сохранённые на устройстве, затем заглушки.
  static Future<BackendConfig> load() async {
    if (AppConfig.isConfigured) {
      return BackendConfig(
        url: AppConfig.supabaseUrl,
        anonKey: AppConfig.supabaseAnonKey,
        fromDeviceStorage: false,
      );
    }
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString(_urlKey);
    final key = prefs.getString(_anonKeyKey);
    if (url != null && key != null && validate(url, key) == null) {
      return BackendConfig(url: url, anonKey: key, fromDeviceStorage: true);
    }
    return BackendConfig(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
      fromDeviceStorage: false,
    );
  }

  /// Сохраняет значения на устройстве.
  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, url);
    await prefs.setString(_anonKeyKey, anonKey);
  }

  /// Синхронная проверка формата. null — значения похожи на правду.
  static String? validate(String url, String anonKey) {
    if (url.isEmpty) return 'Введите URL проекта Supabase.';
    final u = Uri.tryParse(url);
    if (u == null || u.scheme != 'https' || u.host.isEmpty) {
      return 'URL должен быть вида https://<проект>.supabase.co';
    }
    if (anonKey.isEmpty) return 'Введите anon key проекта.';
    if (anonKey.length < 30) {
      return 'Anon key выглядит слишком коротким — скопируйте ключ целиком '
          '(Supabase → Settings → API).';
    }
    return null;
  }

  /// Живая проверка связки URL+ключ запросом к /auth/v1/health.
  /// Возвращает null при успехе или текст ошибки.
  static Future<String?> probe(String url, String anonKey) async {
    final syncProblem = validate(url, anonKey);
    if (syncProblem != null) return syncProblem;

    final base = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    final health = Uri.tryParse('$base/auth/v1/health');
    if (health == null) return 'URL задан неверно.';

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.getUrl(health);
      request.headers.set('apikey', anonKey);
      final response = await request.close();
      await response.transform(utf8.decoder).join();
      if (response.statusCode == 200) return null;
      if (response.statusCode == 401 || response.statusCode == 403) {
        return 'Сервер отклонил ключ (${response.statusCode}). '
            'Проверьте anon key: Supabase → Settings → API.';
      }
      return 'Сервер ответил ${response.statusCode}. Проверьте URL проекта.';
    } on SocketException catch (e) {
      return 'Нет соединения с $base '
          '(${e.osError?.message ?? e.message}). Проверьте URL и интернет.';
    } on HttpException catch (e) {
      return 'Ошибка запроса: ${e.message}';
    } catch (e) {
      return 'Ошибка проверки: $e';
    } finally {
      client.close();
    }
  }
}

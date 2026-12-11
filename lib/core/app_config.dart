/// Runtime configuration.
///
/// Значения Supabase НЕ хранятся в репозитории (правило free-tier: никаких
/// ключей в публичных файлах). Они попадают в сборку через `.env`:
///
///   flutter run --dart-define-from-file=.env
///   flutter build apk --dart-define-from-file=.env
///
/// Локально: скопируйте `.env.example` в `.env` и подставьте URL и anon key
/// своего проекта. CI зашивает их из секретов `SUPABASE_URL` /
/// `SUPABASE_ANON_KEY`. Publishable key создан для публичного использования
/// (RLS защищает данные), но правило проекта — держать его только в `.env`.
///
/// Если конфигурация не задана (пустые значения), приложение показывает
/// экран настройки (lib/features/auth/ui/setup_screen.dart), где URL и
/// anon key вводятся вручную и сохраняются на устройстве.
class AppConfig {
  const AppConfig._();

  static const String placeholderUrl = 'https://YOUR-PROJECT.supabase.co';
  static const String placeholderAnonKey = 'YOUR-ANON-KEY';

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Чистая функция для тестов: считать ли пару (url, key) настоящей
  /// конфигурацией (не заглушкой и не пустотой).
  static bool configuredWith(String url, String key) =>
      url.isNotEmpty &&
      key.isNotEmpty &&
      url != placeholderUrl &&
      key != placeholderAnonKey;

  /// true — в сборку зашита настоящая конфигурация Supabase, и экран
  /// настройки не нужен.
  static bool get isConfigured => configuredWith(supabaseUrl, supabaseAnonKey);

  /// Public STUN servers; TURN подключается в v0.2 (см. ТЗ, раздел 6).
  static const List<Map<String, dynamic>> iceServers = [
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:global.stun.twilio.com:3478'},
  ];

  /// Сколько длится «бульканье» в сценарии 2 «Шрёдингер» до фейковой ошибки.
  static const Duration schrodingerDuration = Duration(seconds: 3);
}

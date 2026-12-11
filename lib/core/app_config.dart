/// Runtime configuration passed via --dart-define.
///
/// flutter run \
///   --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
///
/// Если сборка выполнена без --dart-define (типовой CI-билд без секретов),
/// значения ниже остаются заглушками — тогда при первом запуске приложение
/// показывает экран настройки (lib/features/auth/ui/setup_screen.dart),
/// где URL и anon key вводятся вручную и сохраняются на устройстве.
class AppConfig {
  const AppConfig._();

  static const String placeholderUrl = 'https://YOUR-PROJECT.supabase.co';
  static const String placeholderAnonKey = 'YOUR-ANON-KEY';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: placeholderUrl,
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: placeholderAnonKey,
  );

  /// true — в сборку зашита настоящая конфигурация Supabase, и экран
  /// настройки не нужен.
  static bool get isConfigured =>
      supabaseUrl != placeholderUrl &&
      supabaseAnonKey != placeholderAnonKey &&
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty;

  /// Public STUN servers; TURN подключается в v0.2 (см. ТЗ, раздел 6).
  static const List<Map<String, dynamic>> iceServers = [
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:global.stun.twilio.com:3478'},
  ];

  /// Сколько длится «бульканье» в сценарии 2 «Шрёдингер» до фейковой ошибки.
  static const Duration schrodingerDuration = Duration(seconds: 3);
}

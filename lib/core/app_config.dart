/// Runtime configuration.
///
/// Реальные значения проекта зашиты по умолчанию, чтобы CI-сборка без
/// секретов всё равно работала. Publishable key создан для публичного
/// использования (RLS защищает данные). При необходимости можно
/// переопределить через --dart-define:
///
/// flutter run \
///   --dart-define=SUPABASE_URL=... \
///   --dart-define=SUPABASE_ANON_KEY=...
///
/// Если конфигурация всё же не задана (пустые значения), приложение
/// показывает экран настройки (lib/features/auth/ui/setup_screen.dart),
/// где URL и anon key вводятся вручную и сохраняются на устройстве.
class AppConfig {
  const AppConfig._();

  static const String placeholderUrl = 'https://YOUR-PROJECT.supabase.co';
  static const String placeholderAnonKey = 'YOUR-ANON-KEY';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://mlqwemrauwdtkxqbcaoe.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_o2hLt08_IObH_sQpWRHplQ_c6s2rLcA',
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

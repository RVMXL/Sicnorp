/// Runtime configuration passed via --dart-define.
///
/// flutter run \
///   --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://YOUR-PROJECT.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'YOUR-ANON-KEY',
  );

  /// Public STUN servers; TURN подключается в v0.2 (см. ТЗ, раздел 6).
  static const List<Map<String, dynamic>> iceServers = [
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:global.stun.twilio.com:3478'},
  ];

  /// Сколько длится «бульканье» в сценарии 2 «Шрёдингер» до фейковой ошибки.
  static const Duration schrodingerDuration = Duration(seconds: 3);
}

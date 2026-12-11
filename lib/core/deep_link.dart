/// Ссылки-приглашения Sicnorp (ТЗ, раздел 5, способ 3).
///
/// Формат: `sicnorp://invite/<TOKEN>` — при переходе пользователи
/// автоматически становятся друзьями (обработка в main.dart, HomeShell).
class SicnorpLinks {
  const SicnorpLinks._();

  static const String scheme = 'sicnorp';
  static const String inviteHost = 'invite';

  /// `sicnorp://invite/AB12CD34`.
  static String inviteLink(String token) => '$scheme://$inviteHost/$token';

  /// Достаёт инвайт-токен из deep link; null, если ссылка не инвайт.
  ///
  /// Поддерживаются оба варианта пути: host-based
  /// (`sicnorp://invite/TOKEN`) и path-based (`sicnorp:/invite/TOKEN`,
  /// так ссылку иногда нормализуют системы Android).
  static String? inviteToken(Uri uri) {
    if (uri.scheme.toLowerCase() != scheme) return null;
    final segments = uri.pathSegments;
    if (segments.isEmpty) return null;
    if (uri.host.toLowerCase() == inviteHost) return segments.first;
    if (segments.first.toLowerCase() == inviteHost) return segments.last;
    return null;
  }
}

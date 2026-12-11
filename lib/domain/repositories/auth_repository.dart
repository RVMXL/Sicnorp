import '../entities/profile.dart';

/// Код входа, отправленный на устройство аккаунта (устройство с симкой):
/// кто-то логинится по @нику с нового устройства.
class IncomingLoginCode {
  const IncomingLoginCode({
    required this.id,
    required this.code,
    required this.deviceName,
    required this.expiresAt,
  });

  final String id;
  final String code;
  final String deviceName;
  final DateTime expiresAt;

  bool get isExpired => DateTime.now().toUtc().isAfter(expiresAt);
}

/// Учётные данные входа: выдаются RPC верифицированным устройствам.
///
/// [loginEmail] — технический логин (или настоящая почта, если она
/// привязана), [secret] — секрет устройства. Оба хранятся только на
/// устройстве и позволяют войти без кода подтверждения (устройство
/// с симкой) — как в Telegram.
class StoredCredentials {
  const StoredCredentials({required this.loginEmail, required this.secret});

  final String loginEmail;
  final String secret;
}

abstract interface class AuthRepository {
  Profile? get currentProfile;

  /// Учётные данные, сохранённые на устройстве (если аккаунт уже
  /// создавался на этом устройстве).
  StoredCredentials? get storedCredentials;

  /// Есть живая сессия Supabase (restored из локального хранилища) —
  /// загрузить профиль.
  Future<Profile?> restoreSession();

  /// Регистрация: аккаунт создаётся автоматически по номеру телефона.
  Future<Profile> registerByPhone({
    required String phone,
    required String nickname,
    String? displayName,
    required String deviceName,
  });

  /// Войти в существующий аккаунт на устройстве, где он уже залогинен
  /// (симка вставлена) — по сохранённым учётным данным.
  Future<Profile> signInWithStoredCredentials();

  /// Вход по @нику с нового устройства: код подтверждения придёт в
  /// приложение на устройстве аккаунта (Supabase Realtime).
  Future<void> requestLoginByNickname({
    required String nickname,
    required String deviceName,
  });

  /// Подтверждение входа по коду, показанному на устройстве аккаунта.
  Future<Profile> confirmLoginByNickname({
    required String nickname,
    required String code,
    required String deviceName,
  });

  /// Восстановление по почте (если почта привязана): отправить код.
  Future<void> sendRecoveryEmail(String email);

  /// Восстановление по почте: проверить код и войти.
  Future<Profile> verifyRecoveryEmail({
    required String email,
    required String code,
  });

  /// Привязать почту для восстановления аккаунта (опционально).
  Future<void> attachRecoveryEmail(String email);

  /// Сменить @никнейм.
  Future<Profile> updateNickname(String nickname);

  /// Поток кодов входа, приходящих на ЭТО устройство (оно устройство
  /// аккаунта). Показ диалога — задача UI.
  Stream<IncomingLoginCode> watchIncomingLoginCodes();

  /// Непросмотренные (неиспользованные, неистёкшие) коды входа —
  /// например, если приложение на устройстве аккаунта было закрыто.
  Future<List<IncomingLoginCode>> pendingLoginCodes();

  Future<Profile> refreshProfile();

  Future<void> setOnline(bool online);

  Future<void> setReadyForRoulette(bool ready);

  Future<void> signOut();
}

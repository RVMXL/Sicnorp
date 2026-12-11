import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/profile.dart';
import '../../domain/repositories/auth_repository.dart';

/// Авторизация Sicnorp: аккаунт создаётся автоматически по номеру
/// телефона (RPC sicnorp_register_with_phone), вход с нового устройства —
/// по @нику с кодом, который показывается в приложении на устройстве
/// аккаунта (Supabase Realtime, таблица sicnorp_login_codes). Почта
/// привязывается опционально и используется только для восстановления.
///
/// Технически каждый аккаунт имеет «логин устройства» (loginEmail) и
/// секрет; RPC возвращает их верифицированному устройству, дальше устройство
/// входит через обычный signInWithPassword и хранит их локально — поэтому
/// устройство с симкой восстанавливает вход без всяких кодов.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._client, this._prefs);

  final SupabaseClient _client;
  final SharedPreferences _prefs;

  static const _credLoginKey = 'sicnorp_login_email';
  static const _credSecretKey = 'sicnorp_device_secret';

  Profile? _current;
  StreamController<IncomingLoginCode>? _codeStreamController;
  RealtimeChannel? _codesChannel;

  @override
  Profile? get currentProfile => _current;

  String? get _userId => _client.auth.currentUser?.id;

  @override
  StoredCredentials? get storedCredentials {
    final login = _prefs.getString(_credLoginKey);
    final secret = _prefs.getString(_credSecretKey);
    if (login == null || secret == null) return null;
    return StoredCredentials(loginEmail: login, secret: secret);
  }

  Future<void> _saveCredentials(String loginEmail, String secret) async {
    await _prefs.setString(_credLoginKey, loginEmail);
    await _prefs.setString(_credSecretKey, secret);
  }

  // ------------------------------------------------------------- session

  @override
  Future<Profile?> restoreSession() async {
    final session = _client.auth.currentSession;
    if (session == null) return null;
    try {
      final profile = await _loadProfile();
      return profile;
    } catch (_) {
      // Сессия есть, но профиль не читается — считаем вход не выполненным.
      return null;
    }
  }

  @override
  Future<Profile> signInWithStoredCredentials() async {
    final creds = storedCredentials;
    if (creds == null) {
      throw StateError('На этом устройстве нет сохранённого аккаунта.');
    }
    await _client.auth.signInWithPassword(
      email: creds.loginEmail,
      password: creds.secret,
    );
    return _loadProfile();
  }

  // ---------------------------------------------------------- регистрация

  @override
  Future<Profile> registerByPhone({
    required String phone,
    required String nickname,
    String? displayName,
    required String deviceName,
  }) async {
    final res = await _client.rpc('sicnorp_register_with_phone', params: {
      'p_phone': phone,
      'p_nickname': nickname,
      'p_display_name': displayName,
      'p_device_name': deviceName,
    });
    final loginEmail = res['login_email'] as String;
    final secret = res['secret'] as String;
    await _saveCredentials(loginEmail, secret);
    await _client.auth.signInWithPassword(
      email: loginEmail,
      password: secret,
    );
    return _loadProfile();
  }

  // --------------------------------------------- вход по @нику + код

  @override
  Future<void> requestLoginByNickname({
    required String nickname,
    required String deviceName,
  }) async {
    await _client.rpc('sicnorp_request_login_by_nickname', params: {
      'p_nickname': nickname,
      'p_device_name': deviceName,
    });
  }

  @override
  Future<Profile> confirmLoginByNickname({
    required String nickname,
    required String code,
    required String deviceName,
  }) async {
    final res = await _client.rpc('sicnorp_confirm_login_by_nickname', params: {
      'p_nickname': nickname,
      'p_code': code.trim(),
      'p_device_name': deviceName,
    });
    final loginEmail = res['login_email'] as String;
    final secret = res['secret'] as String;
    await _saveCredentials(loginEmail, secret);
    await _client.auth.signInWithPassword(
      email: loginEmail,
      password: secret,
    );
    return _loadProfile();
  }

  // ------------------------------------------------ восстановление по почте

  @override
  Future<void> sendRecoveryEmail(String email) async {
    await _client.auth.signInWithOtp(
      email: email.trim(),
      shouldCreateUser: false,
    );
  }

  @override
  Future<Profile> verifyRecoveryEmail({
    required String email,
    required String code,
  }) async {
    await _client.auth.verifyOTP(
      type: OtpType.email,
      email: email.trim(),
      token: code.trim(),
    );
    // Сессия получена. Забираем (или генерируем) секрет устройства,
    // чтобы это устройство тоже могло входить без кода.
    final res = await _client.rpc('sicnorp_claim_secret');
    final loginEmail = res['login_email'] as String;
    final secret = res['secret'] as String;
    await _saveCredentials(loginEmail, secret);
    return _loadProfile();
  }

  @override
  Future<void> attachRecoveryEmail(String email) async {
    await _client.rpc('sicnorp_attach_email', params: {
      'p_email': email.trim(),
    });
  }

  @override
  Future<Profile> updateNickname(String nickname) async {
    await _client.rpc('sicnorp_update_nickname', params: {
      'p_nickname': nickname,
    });
    return _loadProfile();
  }

  // -------------------------------------------- коды на устройство аккаунта

  @override
  Stream<IncomingLoginCode> watchIncomingLoginCodes() {
    final controller =
        _codeStreamController ??= StreamController<IncomingLoginCode>.broadcast();
    if (_codesChannel == null) {
      final myId = _userId;
      if (myId == null) return controller.stream;
      _codesChannel = _client
          .channel('sicnorp_login_codes_${myId.substring(0, 8)}')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'sicnorp_login_codes',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: myId,
            ),
            callback: (payload) {
              final row = payload.newRecord;
              if (row.isEmpty) return;
              controller.add(_codeFromMap(row));
            },
          )
          .subscribe();
    }
    return controller.stream;
  }

  @override
  Future<List<IncomingLoginCode>> pendingLoginCodes() async {
    final myId = _userId;
    if (myId == null) return const [];
    final rows = await _client
        .from('sicnorp_login_codes')
        .select()
        .eq('user_id', myId)
        .isFilter('consumed_at', null)
        .gte('expires_at', DateTime.now().toUtc().toIso8601String())
        .order('created_at', ascending: false)
        .limit(5);
    return rows.map(_codeFromMap).toList();
  }

  IncomingLoginCode _codeFromMap(Map<String, dynamic> row) =>
      IncomingLoginCode(
        id: row['id'] as String,
        code: (row['code'] ?? '') as String,
        deviceName: (row['device_name'] ?? 'Новое устройство') as String,
        expiresAt: DateTime.parse(row['expires_at'] as String),
      );

  // ---------------------------------------------------------------- профиль

  @override
  Future<Profile> refreshProfile() => _loadProfile();

  Future<Profile> _loadProfile() async {
    final id = _userId;
    if (id == null) {
      throw StateError('Пользователь не авторизован');
    }
    final row = await _client.from('profiles').select().eq('id', id).single();
    _current = Profile.fromMap(row);
    return _current!;
  }

  @override
  Future<void> setOnline(bool online) async {
    final id = _userId;
    if (id == null) return;
    await _client.from('profiles').update({'is_online': online}).eq('id', id);
  }

  @override
  Future<void> setReadyForRoulette(bool ready) async {
    final id = _userId;
    if (id == null) return;
    await _client
        .from('profiles')
        .update({'ready_for_roulette': ready})
        .eq('id', id);
  }

  @override
  Future<void> signOut() async {
    try {
      await setOnline(false);
    } catch (_) {
      // Сеть могла отвалиться — выходим всё равно.
    }
    _current = null;
    await _codesChannel?.unsubscribe();
    _codesChannel = null;
    await _codeStreamController?.close();
    _codeStreamController = null;
    await _client.auth.signOut();
  }
}

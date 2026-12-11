import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/profile.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._client);

  final SupabaseClient _client;
  Profile? _current;

  @override
  Profile? get currentProfile => _current;

  String? get _userId => _client.auth.currentUser?.id;

  @override
  Future<Profile?> signUp({
    required String email,
    required String password,
    required String username,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'username': username},
    );
    // В проекте с включённым подтверждением email (настройка Supabase по
    // умолчанию) сессии после signUp нет — просим подтвердить почту.
    if (response.session == null) return null;
    return _loadProfile();
  }

  @override
  Future<Profile> signIn({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(email: email, password: password);
    return _loadProfile();
  }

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
    await _client.auth.signOut();
  }
}

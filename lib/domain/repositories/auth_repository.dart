import '../entities/profile.dart';

abstract interface class AuthRepository {
  Profile? get currentProfile;

  /// Возвращает профиль сразу после регистрации. Если в проекте Supabase
  /// включено подтверждение email (настройка по умолчанию), сессии нет —
  /// возвращается null: приложение просит подтвердить почту и войти.
  Future<Profile?> signUp({
    required String email,
    required String password,
    required String username,
  });

  Future<Profile> signIn({
    required String email,
    required String password,
  });

  Future<Profile> refreshProfile();

  Future<void> setOnline(bool online);

  Future<void> setReadyForRoulette(bool ready);

  Future<void> signOut();
}

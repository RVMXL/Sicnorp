import '../entities/profile.dart';

abstract interface class AuthRepository {
  Profile? get currentProfile;

  Future<Profile> signUp({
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

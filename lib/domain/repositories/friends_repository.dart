import '../entities/friendship.dart';
import '../entities/profile.dart';

/// Все 3 способа добавления друзей (ТЗ, раздел 5):
/// @никнейм, хэш телефона, инвайт-токен.
abstract interface class FriendsRepository {
  Future<Profile> findProfileByUsername(String username);

  Future<Profile> findProfileByPhoneHash(String phoneHash);

  Future<Profile> findProfileByInviteToken(String inviteToken);

  Future<Profile?> profileById(String profileId);

  Future<void> sendFriendRequest(String targetProfileId);

  Future<void> acceptRequest(String friendshipId);

  Future<void> declineRequest(String friendshipId);

  /// Все связи пользователя (заявки + друзья) по Realtime.
  Stream<List<Friendship>> watchFriendships(String myId);

  Future<List<Profile>> friendsOf(String myId);
}

import '../entities/friendship.dart';
import '../entities/profile.dart';

/// Способы добавления друзей: @никнейм и ссылка-приглашение.
/// (Номер телефона скрыт сервером и по нему друзей не ищем.)
abstract interface class FriendsRepository {
  Future<Profile> findProfileByNickname(String nickname);

  Future<Profile> findProfileByInviteToken(String inviteToken);

  Future<Profile?> profileById(String profileId);

  Future<void> sendFriendRequest(String targetProfileId);

  Future<void> acceptRequest(String friendshipId);

  Future<void> declineRequest(String friendshipId);

  /// Все связи пользователя (заявки + друзья) по Realtime.
  Stream<List<Friendship>> watchFriendships(String myId);

  Future<List<Profile>> friendsOf(String myId);
}

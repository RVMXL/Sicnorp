import '../../domain/entities/mock_friend.dart';
import '../../domain/repositories/friends_repository.dart';

/// Список мок-контактов главного экрана.
///
/// Это точка подмены для форкнувших: реализуйте [FriendsRepository]
/// на своём бэкенде и зарегистрируйте её в injection.dart.
class MockFriendsRepository implements FriendsRepository {
  const MockFriendsRepository();

  @override
  Future<List<MockFriend>> loadFriends() async => MockFriend.contacts;

  @override
  Future<MockFriend?> friendById(String id) async {
    for (final friend in MockFriend.contacts) {
      if (friend.id.name == id || friend.nickname == id) return friend;
    }
    return null;
  }
}

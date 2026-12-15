import '../entities/mock_friend.dart';

/// Репозиторий друзей.
///
/// В офлайн-демо его реализует [MockFriendsRepository] (список
/// предустановленных мок-контактов). Форкнувшие подменяют его на свой
/// бэкенд: тот же интерфейс + регистрация реализации в injection.dart.
abstract interface class FriendsRepository {
  /// Список друзей для главного экрана.
  Future<List<MockFriend>> loadFriends();

  /// Найти друга по id (для карточки профиля).
  Future<MockFriend?> friendById(String id);
}

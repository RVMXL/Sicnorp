import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Идентификаторы мок-контактов главного экрана.
///
/// Имена и био локализуются через [SicnorpL10n] (friendName/friendBio) —
/// строго RU/EN, без транслитерации.
enum MockFriendId { mom, boss, ex, draftOffice, debtor, unknown }

/// Мок-контакт (актёр офлайн-демо).
class MockFriend extends Equatable {
  const MockFriend({
    required this.id,
    required this.nickname,
    required this.color,
    required this.emoji,
  });

  final MockFriendId id;

  /// Публичный @ник — как в настоящем приложении.
  final String nickname;

  /// Цвет аватара.
  final Color color;

  /// Эмодзи аватара (вместо фото: аватары-фото в офлайн-демо не грузим).
  final String emoji;

  /// Все 6 предустановленных контактов главного экрана.
  static const List<MockFriend> contacts = [
    MockFriend(
      id: MockFriendId.mom,
      nickname: '@mama',
      color: Color(0xFFE76D67),
      emoji: '📞',
    ),
    MockFriend(
      id: MockFriendId.boss,
      nickname: '@boss',
      color: Color(0xFF4A7DD4),
      emoji: '💼',
    ),
    MockFriend(
      id: MockFriendId.ex,
      nickname: '@ex_247',
      color: Color(0xFFB06AB3),
      emoji: '💔',
    ),
    MockFriend(
      id: MockFriendId.draftOffice,
      nickname: '@voenkomat',
      color: Color(0xFF6B9E4E),
      emoji: '🎖',
    ),
    MockFriend(
      id: MockFriendId.debtor,
      nickname: '@debtor300',
      color: Color(0xFFD4A017),
      emoji: '💸',
    ),
    MockFriend(
      id: MockFriendId.unknown,
      nickname: '@unknown',
      color: Color(0xFF7E8A93),
      emoji: '❓',
    ),
  ];

  @override
  List<Object?> get props => [id, nickname, color, emoji];
}

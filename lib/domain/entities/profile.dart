import 'package:equatable/equatable.dart';

/// Профиль пользователя (таблица `profiles`).
///
/// Публичный идентификатор — уникальный [nickname] (@ник), по нему
/// находят друзей. Номер телефона в профиле не хранится и не виден
/// никому: он живёт в Supabase Auth (auth.users.phone).
class Profile extends Equatable {
  const Profile({
    required this.id,
    required this.nickname,
    required this.inviteToken,
    required this.isOnline,
    required this.readyForRoulette,
    this.displayName,
  });

  final String id;
  final String nickname;
  final String? displayName;
  final String inviteToken;
  final bool isOnline;
  final bool readyForRoulette;

  factory Profile.fromMap(Map<String, dynamic> map) => Profile(
        id: map['id'] as String,
        nickname: (map['nickname'] ?? '') as String,
        displayName: map['display_name'] as String?,
        inviteToken: (map['invite_token'] ?? '') as String,
        isOnline: (map['is_online'] ?? false) as bool,
        readyForRoulette: (map['ready_for_roulette'] ?? false) as bool,
      );

  Profile copyWith({
    String? nickname,
    String? displayName,
    bool? readyForRoulette,
  }) =>
      Profile(
        id: id,
        nickname: nickname ?? this.nickname,
        displayName: displayName ?? this.displayName,
        inviteToken: inviteToken,
        isOnline: isOnline,
        readyForRoulette: readyForRoulette ?? this.readyForRoulette,
      );

  @override
  List<Object?> get props => [
        id,
        nickname,
        displayName,
        inviteToken,
        isOnline,
        readyForRoulette,
      ];
}

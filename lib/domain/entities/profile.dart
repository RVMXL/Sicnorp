import 'package:equatable/equatable.dart';

/// Профиль пользователя (таблица `profiles`, ТЗ, раздел 8).
class Profile extends Equatable {
  const Profile({
    required this.id,
    required this.username,
    required this.inviteToken,
    required this.isOnline,
    required this.readyForRoulette,
    this.displayName,
    this.phoneHash,
  });

  final String id;
  final String username;
  final String? displayName;
  final String? phoneHash;
  final String inviteToken;
  final bool isOnline;
  final bool readyForRoulette;

  factory Profile.fromMap(Map<String, dynamic> map) => Profile(
        id: map['id'] as String,
        username: (map['username'] ?? '') as String,
        displayName: map['display_name'] as String?,
        phoneHash: map['phone_hash'] as String?,
        inviteToken: (map['invite_token'] ?? '') as String,
        isOnline: (map['is_online'] ?? false) as bool,
        readyForRoulette: (map['ready_for_roulette'] ?? false) as bool,
      );

  Profile copyWith({bool? readyForRoulette}) => Profile(
        id: id,
        username: username,
        displayName: displayName,
        phoneHash: phoneHash,
        inviteToken: inviteToken,
        isOnline: isOnline,
        readyForRoulette: readyForRoulette ?? this.readyForRoulette,
      );

  @override
  List<Object?> get props => [
        id,
        username,
        displayName,
        phoneHash,
        inviteToken,
        isOnline,
        readyForRoulette,
      ];
}

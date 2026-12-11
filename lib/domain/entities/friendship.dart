import 'package:equatable/equatable.dart';

enum FriendshipStatus { pending, accepted, declined }

FriendshipStatus friendshipStatusFromDb(String value) =>
    FriendshipStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => FriendshipStatus.pending,
    );

/// Заявка/дружба (таблица `friendships`, ТЗ, разделы 5 и 8).
class Friendship extends Equatable {
  const Friendship({
    required this.id,
    required this.requesterId,
    required this.addresseeId,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String requesterId;
  final String addresseeId;
  final FriendshipStatus status;
  final DateTime createdAt;

  factory Friendship.fromMap(Map<String, dynamic> map) => Friendship(
        id: map['id'] as String,
        requesterId: map['requester_id'] as String,
        addresseeId: map['addressee_id'] as String,
        status:
            friendshipStatusFromDb(map['status'] as String? ?? 'pending'),
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  @override
  List<Object?> get props => [id, requesterId, addresseeId, status];
}

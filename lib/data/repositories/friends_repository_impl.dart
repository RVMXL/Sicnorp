import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/friendship.dart';
import '../../domain/entities/profile.dart';
import '../../domain/repositories/friends_repository.dart';

class FriendsRepositoryImpl implements FriendsRepository {
  FriendsRepositoryImpl(this._client);

  final SupabaseClient _client;

  String get _myId => _client.auth.currentUser?.id ?? '';

  @override
  Future<Profile> findProfileByUsername(String username) async {
    final rows = await _client
        .from('profiles')
        .select()
        .ilike('username', username)
        .limit(1);
    if (rows.isEmpty) {
      throw StateError('Пользователь @$username не найден');
    }
    return Profile.fromMap(rows.first);
  }

  @override
  Future<Profile> findProfileByPhoneHash(String phoneHash) async {
    final rows = await _client
        .from('profiles')
        .select()
        .eq('phone_hash', phoneHash)
        .limit(1);
    if (rows.isEmpty) {
      throw StateError('По хэшу телефона никого не найдено');
    }
    return Profile.fromMap(rows.first);
  }

  @override
  Future<Profile> findProfileByInviteToken(String inviteToken) async {
    final rows = await _client
        .from('profiles')
        .select()
        .eq('invite_token', inviteToken.trim().toUpperCase())
        .limit(1);
    if (rows.isEmpty) {
      throw StateError('Инвайт-токен не найден');
    }
    return Profile.fromMap(rows.first);
  }

  @override
  Future<Profile?> profileById(String profileId) async {
    final rows =
        await _client.from('profiles').select().eq('id', profileId).limit(1);
    if (rows.isEmpty) return null;
    return Profile.fromMap(rows.first);
  }

  @override
  Future<void> sendFriendRequest(String targetProfileId) async {
    await _client.from('friendships').insert({
      'requester_id': _myId,
      'addressee_id': targetProfileId,
      'status': 'pending',
    });
  }

  @override
  Future<void> acceptRequest(String friendshipId) =>
      _setFriendshipStatus(friendshipId, 'accepted');

  @override
  Future<void> declineRequest(String friendshipId) =>
      _setFriendshipStatus(friendshipId, 'declined');

  Future<void> _setFriendshipStatus(String friendshipId, String status) async {
    final patch = <String, dynamic>{'status': status};
    if (status == 'accepted') {
      patch['accepted_at'] = DateTime.now().toUtc().toIso8601String();
    }
    await _client.from('friendships').update(patch).eq('id', friendshipId);
  }

  /// Две Realtime-подписки (как addressee и как requester) сливаются
  /// в один broadcast-поток.
  @override
  Stream<List<Friendship>> watchFriendships(String myId) {
    final controller = StreamController<List<Friendship>>.broadcast();
    final latest = <String, Map<String, dynamic>>{};

    void push() {
      if (controller.isClosed) return;
      controller.add(
        latest.values.map(Friendship.fromMap).toList(growable: false),
      );
    }

    void absorb(List<Map<String, dynamic>> rows) {
      for (final row in rows) {
        latest[row['id'] as String] = row;
      }
      push();
    }

    Stream<List<Map<String, dynamic>>> side(String column) =>
        _client.from('friendships').stream(primaryKey: ['id']).eq(column, myId);

    final subs = <StreamSubscription<List<Map<String, dynamic>>>>[
      side('addressee_id').listen(absorb),
      side('requester_id').listen(absorb),
    ];

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
    };

    return controller.stream;
  }

  @override
  Future<List<Profile>> friendsOf(String myId) async {
    final rows = await _client
        .from('friendships')
        .select('requester_id, addressee_id')
        .eq('status', 'accepted')
        .or('requester_id.eq.$myId,addressee_id.eq.$myId');

    final ids = <String>{};
    for (final row in rows) {
      final requester = row['requester_id'] as String;
      final addressee = row['addressee_id'] as String;
      ids.add(requester == myId ? addressee : requester);
    }
    if (ids.isEmpty) return const [];

    final profiles = await _client
        .from('profiles')
        .select()
        .inFilter('id', ids.toList());
    return profiles.map(Profile.fromMap).toList();
  }
}

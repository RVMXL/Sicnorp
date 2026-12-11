import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/friendship.dart';
import '../../../domain/entities/profile.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../domain/repositories/friends_repository.dart';

/// Как ищем друга: @никнейм или ссылка-приглашение.
/// (Номер телефона скрыт и по нему друзей больше не ищем.)
enum FriendAddMode { nickname, inviteToken }

// ------------------------------------------------------------------ events

sealed class FriendsEvent {
  const FriendsEvent();
}

class FriendsStarted extends FriendsEvent {
  const FriendsStarted(this.profile);

  final Profile profile;
}

class FriendAdded extends FriendsEvent {
  const FriendAdded(this.mode, this.value);

  final FriendAddMode mode;
  final String value;
}

class RequestAccepted extends FriendsEvent {
  const RequestAccepted(this.friendshipId);

  final String friendshipId;
}

class RequestDeclined extends FriendsEvent {
  const RequestDeclined(this.friendshipId);

  final String friendshipId;
}

class FriendsErrorShown extends FriendsEvent {
  const FriendsErrorShown();
}

/// Профиль текущего пользователя обновился (сменился никнейм).
class FriendsProfileUpdated extends FriendsEvent {
  const FriendsProfileUpdated(this.profile);

  final Profile profile;
}

class _FriendshipsChanged extends FriendsEvent {
  const _FriendshipsChanged(this.list);

  final List<Friendship> list;
}

// ------------------------------------------------------------------ states

class FriendsState {
  const FriendsState({
    required this.profile,
    this.friends = const [],
    this.requests = const [],
    this.profiles = const {},
    this.busy = false,
    this.error,
  });

  final Profile profile;
  final List<Profile> friends;
  final List<Friendship> requests;
  final Map<String, Profile> profiles;
  final bool busy;
  final String? error;

  FriendsState copyWith({
    List<Profile>? friends,
    List<Friendship>? requests,
    Map<String, Profile>? profiles,
    bool? busy,
    String? error,
    bool clearError = false,
  }) {
    return FriendsState(
      profile: profile,
      friends: friends ?? this.friends,
      requests: requests ?? this.requests,
      profiles: profiles ?? this.profiles,
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// -------------------------------------------------------------------- bloc

class FriendsBloc extends Bloc<FriendsEvent, FriendsState> {
  FriendsBloc({
    required FriendsRepository friendsRepository,
    required AuthRepository authRepository,
    required Profile profile,
  })  : _repo = friendsRepository,
        _auth = authRepository,
        super(FriendsState(profile: profile)) {
    on<FriendsStarted>(_onStarted);
    on<FriendAdded>(_onAdded);
    on<RequestAccepted>(_onAccepted);
    on<RequestDeclined>(_onDeclined);
    on<FriendsErrorShown>(_onErrorShown);
    on<FriendsProfileUpdated>(_onProfileUpdated);
    on<_FriendshipsChanged>(_onChanged);

    _sub = _repo
        .watchFriendships(profile.id)
        .listen((list) => add(_FriendshipsChanged(list)));
  }

  final FriendsRepository _repo;
  final AuthRepository _auth;
  StreamSubscription<List<Friendship>>? _sub;

  Future<void> _onStarted(
    FriendsStarted event,
    Emitter<FriendsState> emit,
  ) async {
    try {
      await _auth.setOnline(true);
    } catch (_) {
      // Сеть могла отвалиться — профиль уже загружен.
    }
    await _refresh(emit);
  }

  Future<void> _refresh(Emitter<FriendsState> emit) async {
    try {
      final friends = await _repo.friendsOf(state.profile.id);
      emit(state.copyWith(friends: friends, busy: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
    }
  }

  Future<void> _onChanged(
    _FriendshipsChanged event,
    Emitter<FriendsState> emit,
  ) async {
    final myId = state.profile.id;
    final pending = event.list
        .where((f) =>
            f.status == FriendshipStatus.pending && f.addresseeId == myId)
        .toList();

    final cache = Map<String, Profile>.from(state.profiles);
    for (final request in pending) {
      if (!cache.containsKey(request.requesterId)) {
        final profile = await _repo.profileById(request.requesterId);
        if (profile != null) cache[request.requesterId] = profile;
      }
    }

    emit(state.copyWith(requests: pending, profiles: cache));
    await _refresh(emit);
  }

  Future<void> _onProfileUpdated(
    FriendsProfileUpdated event,
    Emitter<FriendsState> emit,
  ) async {
    emit(FriendsState(
      profile: event.profile,
      friends: state.friends,
      requests: state.requests,
      profiles: state.profiles,
    ));
  }

  Future<void> _onAdded(FriendAdded event, Emitter<FriendsState> emit) async {
    emit(state.copyWith(busy: true, clearError: true));
    try {
      Profile target;
      switch (event.mode) {
        case FriendAddMode.nickname:
          target = await _repo.findProfileByNickname(event.value);
          break;
        case FriendAddMode.inviteToken:
          target = await _repo.findProfileByInviteToken(event.value);
          break;
      }
      if (target.id == state.profile.id) {
        throw StateError('Себя добавить нельзя — вы и так безупречны');
      }
      await _repo.sendFriendRequest(target.id);
      await _refresh(emit);
    } catch (e) {
      emit(state.copyWith(busy: false, error: _readable(e)));
    }
  }

  Future<void> _onAccepted(
    RequestAccepted event,
    Emitter<FriendsState> emit,
  ) async {
    await _repo.acceptRequest(event.friendshipId);
  }

  Future<void> _onDeclined(
    RequestDeclined event,
    Emitter<FriendsState> emit,
  ) async {
    await _repo.declineRequest(event.friendshipId);
  }

  Future<void> _onErrorShown(
    FriendsErrorShown event,
    Emitter<FriendsState> emit,
  ) async {
    emit(state.copyWith(clearError: true));
  }

  String _readable(Object error) {
    return error.toString().replaceFirst(RegExp(r'^(StateError|Exception):\s*'), '');
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}

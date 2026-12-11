import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/profile.dart';
import '../../../domain/repositories/auth_repository.dart';

// ------------------------------------------------------------------ events

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

class AuthSignUpRequested extends AuthEvent {
  const AuthSignUpRequested({
    required this.email,
    required this.password,
    required this.username,
  });

  final String email;
  final String password;
  final String username;

  @override
  List<Object?> get props => [email, password, username];
}

class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

/// Переключатель готовности к «Социальной рулетке» (сценарий 5):
/// подписывает/отписывает профиль в пуле roulette_pool.
class AuthRouletteReadyChanged extends AuthEvent {
  const AuthRouletteReadyChanged(this.ready);

  final bool ready;

  @override
  List<Object?> get props => [ready];
}

// ------------------------------------------------------------------ states

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

class AuthUnknown extends AuthState {
  const AuthUnknown();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class Authenticated extends AuthState {
  const Authenticated(this.profile);

  final Profile profile;

  @override
  List<Object?> get props => [profile];
}

class Unauthenticated extends AuthState {
  const Unauthenticated({this.error});

  final String? error;

  @override
  List<Object?> get props => [error];
}

// -------------------------------------------------------------------- bloc

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._auth) : super(const AuthUnknown()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthSignInRequested>(_onSignIn);
    on<AuthSignUpRequested>(_onSignUp);
    on<AuthSignOutRequested>(_onSignOut);
    on<AuthRouletteReadyChanged>(_onRouletteReadyChanged);
  }

  final AuthRepository _auth;

  Future<void> _onCheck(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final profile = await _auth.refreshProfile();
      await _auth.setOnline(true);
      emit(Authenticated(profile));
    } catch (_) {
      emit(const Unauthenticated());
    }
  }

  Future<void> _onSignIn(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final profile = await _auth.signIn(
        email: event.email,
        password: event.password,
      );
      await _auth.setOnline(true);
      emit(Authenticated(profile));
    } catch (e) {
      emit(Unauthenticated(error: _readable(e)));
    }
  }

  Future<void> _onSignUp(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final profile = await _auth.signUp(
        email: event.email,
        password: event.password,
        username: event.username,
      );
      await _auth.setOnline(true);
      emit(Authenticated(profile));
    } catch (e) {
      emit(Unauthenticated(error: _readable(e)));
    }
  }

  Future<void> _onSignOut(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Сетевые проблемы не мешают локальному выходу.
    }
    emit(const Unauthenticated());
  }

  Future<void> _onRouletteReadyChanged(
    AuthRouletteReadyChanged event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await _auth.setReadyForRoulette(event.ready);
    } catch (_) {
      // Не удалось — переключатель останется в прежнем положении.
      return;
    }
    final current = state;
    if (current is Authenticated) {
      emit(Authenticated(
        current.profile.copyWith(readyForRoulette: event.ready),
      ));
    }
  }

  String _readable(Object error) {
    final text = error.toString();
    return text.replaceFirst(RegExp(r'^(AuthException|StateError):\s*'), '');
  }
}

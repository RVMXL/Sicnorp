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

/// Регистрация: аккаунт создаётся автоматически по номеру телефона.
class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({
    required this.phone,
    required this.nickname,
    this.displayName,
    required this.deviceName,
  });

  final String phone;
  final String nickname;
  final String? displayName;
  final String deviceName;

  @override
  List<Object?> get props => [phone, nickname, displayName, deviceName];
}

/// Вход на устройстве, где аккаунт уже залогинен (симка вставлена).
class AuthStoredCredentialsSignInRequested extends AuthEvent {
  const AuthStoredCredentialsSignInRequested();
}

/// Запрос входа по @нику с нового устройства.
class AuthLoginByNicknameRequested extends AuthEvent {
  const AuthLoginByNicknameRequested({
    required this.nickname,
    required this.deviceName,
  });

  final String nickname;
  final String deviceName;

  @override
  List<Object?> get props => [nickname, deviceName];
}

/// Подтверждение кода, показанного на устройстве аккаунта.
class AuthConfirmLoginCode extends AuthEvent {
  const AuthConfirmLoginCode({
    required this.nickname,
    required this.code,
    required this.deviceName,
  });

  final String nickname;
  final String code;
  final String deviceName;

  @override
  List<Object?> get props => [nickname, code, deviceName];
}

/// Восстановление по почте: отправить код.
class AuthRecoveryEmailRequested extends AuthEvent {
  const AuthRecoveryEmailRequested(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

/// Восстановление по почте: проверить код.
class AuthRecoveryEmailVerified extends AuthEvent {
  const AuthRecoveryEmailVerified({required this.email, required this.code});

  final String email;
  final String code;

  @override
  List<Object?> get props => [email, code];
}

/// Профиль обновлён (например, сменился никнейм в настройках).
class AuthProfileUpdated extends AuthEvent {
  const AuthProfileUpdated(this.profile);

  final Profile profile;

  @override
  List<Object?> get props => [profile];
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

/// Код входа отправлен на устройство аккаунта — ждём ввода.
class AuthAwaitingLoginCode extends AuthState {
  const AuthAwaitingLoginCode({
    required this.nickname,
    required this.deviceName,
    this.error,
  });

  final String nickname;
  final String deviceName;
  final String? error;

  @override
  List<Object?> get props => [nickname, deviceName, error];
}

/// Код восстановления отправлен на почту — ждём ввода.
class AuthAwaitingEmailCode extends AuthState {
  const AuthAwaitingEmailCode({required this.email, this.error});

  final String email;
  final String? error;

  @override
  List<Object?> get props => [email, error];
}

// -------------------------------------------------------------------- bloc

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._auth) : super(const AuthUnknown()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthStoredCredentialsSignInRequested>(_onStoredSignIn);
    on<AuthLoginByNicknameRequested>(_onLoginByNickname);
    on<AuthConfirmLoginCode>(_onConfirmLoginCode);
    on<AuthRecoveryEmailRequested>(_onRecoveryEmail);
    on<AuthRecoveryEmailVerified>(_onRecoveryVerified);
    on<AuthProfileUpdated>(_onProfileUpdated);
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
      // 1) Живая сессия Supabase (restored) — устройство с симкой.
      final restored = await _auth.restoreSession();
      if (restored != null) {
        await _auth.setOnline(true);
        emit(Authenticated(restored));
        return;
      }
      // 2) Есть сохранённые учётные данные — тихий вход.
      if (_auth.storedCredentials != null) {
        final profile = await _auth.signInWithStoredCredentials();
        await _auth.setOnline(true);
        emit(Authenticated(profile));
        return;
      }
      emit(const Unauthenticated());
    } catch (e) {
      emit(Unauthenticated(error: _readable(e)));
    }
  }

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final profile = await _auth.registerByPhone(
        phone: event.phone,
        nickname: event.nickname,
        displayName: event.displayName?.trim().isEmpty == true
            ? null
            : event.displayName?.trim(),
        deviceName: event.deviceName,
      );
      await _auth.setOnline(true);
      emit(Authenticated(profile));
    } catch (e) {
      emit(Unauthenticated(error: _readable(e)));
    }
  }

  Future<void> _onStoredSignIn(
    AuthStoredCredentialsSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final profile = await _auth.signInWithStoredCredentials();
      await _auth.setOnline(true);
      emit(Authenticated(profile));
    } catch (e) {
      emit(Unauthenticated(error: _readable(e)));
    }
  }

  Future<void> _onLoginByNickname(
    AuthLoginByNicknameRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _auth.requestLoginByNickname(
        nickname: event.nickname,
        deviceName: event.deviceName,
      );
      emit(AuthAwaitingLoginCode(
        nickname: event.nickname,
        deviceName: event.deviceName,
      ));
    } catch (e) {
      emit(Unauthenticated(error: _readable(e)));
    }
  }

  Future<void> _onConfirmLoginCode(
    AuthConfirmLoginCode event,
    Emitter<AuthState> emit,
  ) async {
    final waiting = state is AuthAwaitingLoginCode
        ? state as AuthAwaitingLoginCode
        : AuthAwaitingLoginCode(
            nickname: event.nickname, deviceName: event.deviceName);
    emit(AuthAwaitingLoginCode(
      nickname: waiting.nickname,
      deviceName: waiting.deviceName,
    ));
    try {
      final profile = await _auth.confirmLoginByNickname(
        nickname: event.nickname,
        code: event.code,
        deviceName: event.deviceName,
      );
      await _auth.setOnline(true);
      emit(Authenticated(profile));
    } catch (e) {
      emit(AuthAwaitingLoginCode(
        nickname: waiting.nickname,
        deviceName: waiting.deviceName,
        error: _readable(e),
      ));
    }
  }

  Future<void> _onRecoveryEmail(
    AuthRecoveryEmailRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _auth.sendRecoveryEmail(event.email);
      emit(AuthAwaitingEmailCode(email: event.email));
    } catch (e) {
      emit(Unauthenticated(error: _readable(e)));
    }
  }

  Future<void> _onRecoveryVerified(
    AuthRecoveryEmailVerified event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final profile = await _auth.verifyRecoveryEmail(
        email: event.email,
        code: event.code,
      );
      await _auth.setOnline(true);
      emit(Authenticated(profile));
    } catch (e) {
      emit(AuthAwaitingEmailCode(
        email: event.email,
        error: _readable(e),
      ));
    }
  }

  void _onProfileUpdated(
    AuthProfileUpdated event,
    Emitter<AuthState> emit,
  ) {
    emit(Authenticated(event.profile));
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

  /// Человекочитаемые тексты вместо сырых ошибок Supabase/сети и кодов
  /// `sicnorp:*` из RPC.
  String _readable(Object error) {
    final text = error.toString();
    final message = text.replaceFirst(
      RegExp(r'^(AuthException|PostgrestException|StateError|Exception):\s*'),
      '',
    );
    final t = message.toLowerCase();

    const codes = {
      'sicnorp:bad_phone': 'Некорректный номер телефона. Пример: +79001234567.',
      'sicnorp:phone_taken': 'Аккаунт с этим номером уже создан. Войдите по '
          '@нику — код придёт на устройство с симкой.',
      'sicnorp:bad_nickname': 'Никнейм: 3–20 символов, латиница, цифры и «_».',
      'sicnorp:nickname_taken': 'Этот @ник уже занят — придумайте другой.',
      'sicnorp:nickname_not_found': 'Пользователь с таким @ником не найден.',
      'sicnorp:bad_code': 'Неверный или просроченный код. Запросите новый.',
      'sicnorp:too_many_requests': 'Слишком часто. Подождите минуту и '
          'попробуйте снова.',
      'sicnorp:bad_email': 'Некорректный адрес почты.',
      'sicnorp:email_taken': 'Эта почта уже привязана к другому аккаунту.',
      'sicnorp:not_authenticated': 'Нужно войти в аккаунт.',
    };
    for (final entry in codes.entries) {
      if (message.contains(entry.key)) return entry.value;
    }

    if (t.contains('email not confirmed')) {
      return 'Почта не подтверждена. Используйте вход по одноразовому коду '
          'из письма.';
    }
    if (t.contains('invalid login credentials') ||
        t.contains('invalid_credentials')) {
      return 'Вход не выполнен: неверные данные.';
    }
    if (t.contains('signups not allowed') || t.contains('disable_signup')) {
      return 'Регистрация недоступна на сервере.';
    }
    if (t.contains('over_email_send_rate_limit') || t.contains('429')) {
      return 'Слишком часто. Подождите несколько минут и попробуйте снова.';
    }
    if (t.contains('42p01') ||
        (t.contains('relation') && t.contains('does not exist'))) {
      return 'Таблицы Supabase не созданы: выполните SQL-файлы из папки '
          'supabase/migrations в SQL Editor проекта (по порядку).';
    }
    if (t.contains('failed host lookup') ||
        t.contains('socketexception') ||
        t.contains('connection refused') ||
        t.contains('connection closed') ||
        t.contains('connection errored') ||
        t.contains('clientexception') ||
        t.contains('your-project.supabase.co')) {
      return 'Нет связи с сервером Supabase. Проверьте интернет и настройки '
          'проекта — они задаются на экране настройки при первом запуске.';
    }
    if (message.trim().isEmpty) return 'Неизвестная ошибка авторизации.';
    return message;
  }
}

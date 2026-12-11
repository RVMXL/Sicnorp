import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'core/backend_config.dart';
import 'core/deep_link.dart';
import 'core/theme.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/ui/incoming_code_listener.dart';
import 'features/auth/ui/login_screen.dart';
import 'features/auth/ui/setup_screen.dart';
import 'features/call/bloc/call_bloc.dart';
import 'features/call/ui/call_screens.dart';
import 'features/friends/bloc/friends_bloc.dart';
import 'features/friends/ui/friends_screen.dart';
import 'injection.dart';
import 'domain/entities/profile.dart';
import 'domain/repositories/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = await BackendConfig.load();
  await _initSupabase(config);
  await configureDependencies();
  runApp(SicnorpApp(key: ValueKey('root-${config.url}'), config: config));
}

Future<void> _initSupabase(BackendConfig config) async {
  await Supabase.initialize(
    url: config.url,
    // anonKey поддерживается всеми версиями supabase_flutter 2.x;
    // переезд на publishableKey — в v0.2.
    // ignore: deprecated_member_use
    anonKey: config.anonKey,
  );
}

/// Перезапуск приложения после экрана настройки Supabase: закрываем
/// старый клиент, открываем новый, пересобираем зависимости и дерево
/// виджетов (новый ValueKey в runApp).
Future<void> restartWithConfig(BackendConfig config) async {
  try {
    await Supabase.instance.dispose();
  } catch (_) {
    // Первый запуск ещё неинициализированного клиента — не критично.
  }
  await _initSupabase(config);
  getIt.reset();
  await configureDependencies();
  runApp(SicnorpApp(key: ValueKey('root-${config.url}'), config: config));
}

class SicnorpApp extends StatelessWidget {
  const SicnorpApp({super.key, required this.config});

  final BackendConfig config;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>(
      create: (_) => getIt<AuthBloc>(),
      child: MaterialApp(
        title: 'Sicnorp',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        home: config.needsSetup
            ? SetupScreen(onConfigured: restartWithConfig)
            : const AuthGate(),
      ),
    );
  }
}

/// Вход или сразу экран друзей, если сессия жива.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(const AuthCheckRequested());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is AuthLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (state is Authenticated) {
          return HomeShell(profile: state.profile);
        }
        return const LoginScreen();
      },
    );
  }
}

/// Раковина приложения: экран друзей + полноэкранная подмена на экраны
/// звонка в зависимости от состояния CallBloc. Здесь же живёт обработка
/// deep link `sicnorp://invite/<token>`: переход по ссылке-приглашению
/// автоматически отправляет заявку в друзья (ТЗ, раздел 5, способ 3).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.profile});

  final Profile profile;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _handleDeepLinks();
  }

  Future<void> _handleDeepLinks() async {
    try {
      final links = AppLinks();
      // Холодный старт: приложение открыли прямо по ссылке.
      final initial = await links.getInitialLink();
      if (initial != null) _processInvite(initial);
      // Тёплый старт: ссылка пришла в уже запущенное приложение.
      _linkSub = links.uriLinkStream.listen(_processInvite);
    } catch (_) {
      // Deep link недоступен (например, на десктопе) — не критично.
    }
  }

  void _processInvite(Uri uri) {
    final token = SicnorpLinks.inviteToken(uri);
    if (token == null || !mounted) return;
    context.read<FriendsBloc>().add(FriendAdded(FriendAddMode.inviteToken, token));
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<FriendsBloc>(
          create: (_) => getIt<FriendsBloc>(param1: widget.profile),
        ),
        BlocProvider<CallBloc>(
          create: (_) => getIt<CallBloc>(param1: widget.profile.id),
        ),
      ],
      // Слушаем коды входа: на этом устройстве аккаунт залогинен, и если
      // кто-то входит по @нику с нового устройства — показываем код.
      child: IncomingCodeListener(
        auth: getIt<AuthRepository>(),
        child: BlocBuilder<CallBloc, CallState>(
          builder: (context, callState) {
          final state = callState;
          if (state is CallIncoming) {
            return IncomingCallScreen(state: state);
          }
          if (state is CallRingingOutgoing) {
            return OutgoingCallScreen(state: state);
          }
          if (state is CallRedirecting) {
            return RedirectingScreen(state: state);
          }
          if (state is CallActive) {
            return ActiveCallScreen(state: state);
          }
          if (state is CallEnded) {
            return CallEndedScreen(state: state);
          }
          return const FriendsScreen();
          },
        ),
      ),
    );
  }
}

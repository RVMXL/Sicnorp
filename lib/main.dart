import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'domain/entities/call_flow.dart';
import 'features/call/bloc/call_bloc.dart';
import 'features/call/ui/active_call_screen.dart';
import 'features/call/ui/call_ended_screen.dart';
import 'features/call/ui/incoming_call_screen.dart';
import 'features/friends/ui/friends_screen.dart';
import 'injection.dart';
import 'l10n/app_l10n.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  getIt<LocaleCubit>().restore();
  runApp(const SicnorpApp());
}

class SicnorpApp extends StatelessWidget {
  const SicnorpApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Провайдеры стоят НАД MaterialApp, а не внутри home-маршрута:
    // push-экраны (карточка контакта, симулятор эффекта) — сиблинги
    // home-маршрута, и InheritedWidget изнутри home до них не доходит.
    // Раньше BlocProvider<CallBloc> жил в HomeShell, из-за чего кнопка
    // «Позвони мне» на карточке падала с ProviderNotFoundException.
    return MultiBlocProvider(
      providers: [
        BlocProvider<CallBloc>(create: (_) => getIt<CallBloc>()),
        BlocProvider<LocaleCubit>(create: (_) => getIt<LocaleCubit>()),
      ],
      child: BlocBuilder<LocaleCubit, AppLocale?>(
        builder: (context, chosenLocale) {
          // null — следуем за системной локалью (ru* -> русский).
          return MaterialApp(
            title: 'Sicnorp',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark(),
            locale: chosenLocale == null
                ? null
                : Locale(chosenLocale.name),
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('ru'),
              Locale('en'),
            ],
            home: const HomeShell(),
          );
        },
      ),
    );
  }
}

/// Раковина приложения: экран друзей, который при звонке целиком
/// подменяется экранами вызова по состоянию CallBloc. CallBloc читается
/// из провайдера над MaterialApp — он виден и на push-маршрутах.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CallBloc, CallState>(
      builder: (context, state) {
        return switch (state) {
          CallDialing() => _DialingOverlay(flow: state.flow),
          CallIncoming() => IncomingCallScreen(flow: state.flow),
          CallActive() => ActiveCallScreen(flow: state.flow),
          CallEnded() => CallEndedScreen(flow: state.flow),
          _ => const FriendsScreen(),
        };
      },
    );
  }
}

/// Краткая «дозвонка» перед симуляцией входящего вызова.
class _DialingOverlay extends StatelessWidget {
  const _DialingOverlay({required this.flow});

  final CallFlow flow;

  @override
  Widget build(BuildContext context) {
    final friend = flow.friend;
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (friend != null)
              Text(
                '${friend.nickname} ${SicnorpL10n.of(context).demoContactNote}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            const SizedBox(height: 16),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

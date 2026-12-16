import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sicnorp/data/repositories/mock_friends_repository.dart';
import 'package:sicnorp/domain/entities/call_flow.dart';
import 'package:sicnorp/domain/entities/mock_friend.dart';
import 'package:sicnorp/domain/repositories/calls_repository.dart';
import 'package:sicnorp/domain/repositories/friends_repository.dart';
import 'package:sicnorp/features/call/bloc/call_bloc.dart';
import 'package:sicnorp/features/call/ui/incoming_call_screen.dart';
import 'package:sicnorp/injection.dart';
import 'package:sicnorp/l10n/app_l10n.dart';
import 'package:sicnorp/main.dart';

/// Фейковый репозиторий звонков для теста UI-цепочки: без аудио и
/// таймеров, фазы переключаются по требованию теста. Аудио-плагины
/// (рингтон, микрофон) в тестах не трогаем — это путь MockCallService,
/// покрытый unit-тестами эффектов; здесь проверяем именно связку
/// «кнопка → CallBloc → экран».
class _FakeCallsRepository implements CallsRepository {
  final _controller = StreamController<CallFlow>.broadcast();
  CallFlow _current = const CallFlow.idle();

  @override
  CallFlow get current => _current;

  @override
  Stream<CallFlow> get flow => _controller.stream;

  void emit(CallFlow flow) {
    _current = flow;
    _controller.add(flow);
  }

  @override
  Future<void> simulateIncomingCall(MockFriend from) async =>
      emit(CallFlow.dialing(from));

  @override
  Future<void> accept() async =>
      emit(CallFlow.active(_current.friend!));

  @override
  Future<void> decline() async =>
      emit(CallFlow.ended(_current.friend!, CallEndReason.declined));

  @override
  Future<void> hangUp() async =>
      emit(CallFlow.ended(_current.friend!, CallEndReason.hangUp));

  @override
  Future<void> reset() async => emit(const CallFlow.idle());

  @override
  Future<void> setRingtonePaused(bool paused) async {}

  @override
  Future<void> dispose() async => _controller.close();
}

/// Дымовой тест офлайн-демо: приложение сразу показывает список
/// мок-контактов — без регистрации, входа и экрана настройки бэкенда.
void main() {
  // get_it reset() асинхронный: очистка реестра происходит после
  // dispose зарегистрированных объектов. Не-awaited reset гонится
  // параллельно с configureDependencies и опустошает реестр ПОСЛЕ
  // регистрации — поэтому обязательно await.
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await getIt.reset();
  });

  Future<void> setupApp(WidgetTester tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await configureDependencies();
    getIt<LocaleCubit>().restore();
    await tester.pumpWidget(const SicnorpApp());
    await tester.pumpAndSettle();
  }

  testWidgets('SicnorpApp стартует прямо со списком друзей',
      (tester) async {
    await setupApp(tester);

    // 6 мок-контактов на главном экране.
    expect(find.byType(ListTile), findsNWidgets(6));

    // Плашка офлайн-режима на месте.
    expect(find.text('OFFLINE DEMO'), findsOneWidget);
  });

  testWidgets('локализация: переключатель RU/EN меняет список друзей',
      (tester) async {
    await setupApp(tester);
    final localeCubit = getIt<LocaleCubit>();

    await localeCubit.set(AppLocale.ru);
    await tester.pumpAndSettle();
    expect(find.text('Друзья'), findsOneWidget);
    expect(find.text('Мама'), findsOneWidget);
    expect(find.text('Военкомат'), findsOneWidget);

    await localeCubit.set(AppLocale.en);
    await tester.pumpAndSettle();
    expect(find.text('Friends'), findsOneWidget);
    expect(find.text('Mom'), findsOneWidget);
    expect(find.text('Draft Office'), findsOneWidget);
  });

  testWidgets('кнопка «Позвони мне» запускает входящий вызов',
      (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // Минимальный DI без аудио-плагинов: фейковый сервис звонков.
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    getIt
      ..registerLazySingleton<SharedPreferences>(() => prefs)
      ..registerLazySingleton<LocaleCubit>(() => LocaleCubit(prefs))
      ..registerLazySingleton<FriendsRepository>(MockFriendsRepository.new)
      ..registerLazySingleton<CallsRepository>(_FakeCallsRepository.new)
      ..registerFactory<CallBloc>(() => CallBloc(getIt<CallsRepository>()));
    getIt<LocaleCubit>().restore();

    await tester.pumpWidget(const SicnorpApp());
    await tester.pumpAndSettle();

    // Открываем карточку первого контакта — это push-маршрут поверх
    // списка. До фикса CallBloc здесь не находился, и кнопка
    // «Позвони мне» молча падала ProviderNotFoundException-ом.
    await tester.tap(find.byType(ListTile).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Жмём кнопку «Позвони мне». Внимание: ElevatedButton.icon строит
    // приватный подкласс _ElevatedButtonWithIcon, поэтому точный
    // find.byType(ElevatedButton) его не находит — берём по подтипу.
    await tester
        .tap(find.byWidgetPredicate((widget) => widget is ElevatedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Контакт «набирает»: симуляция стартовала.
    expect(getIt<CallsRepository>().current.phase, CallPhase.dialing);

    // «Абонент взял трубку» — экран входящего вызова с пультом хаоса.
    final calls = getIt<CallsRepository>() as _FakeCallsRepository;
    calls.emit(CallFlow.incoming(calls.current.friend!));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(getIt<CallsRepository>().current.phase, CallPhase.incoming);
    expect(find.byType(IncomingCallScreen), findsOneWidget);

    // Отклоняем — назад к экрану «Разговор окончен». Пульсация аватара
    // бесконечна, поэтому в этом тесте только pump, не pumpAndSettle.
    await tester.tap(find.byIcon(Icons.call_end));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(getIt<CallsRepository>().current.phase, CallPhase.ended);
  });
}

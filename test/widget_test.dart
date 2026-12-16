import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sicnorp/domain/entities/call_flow.dart';
import 'package:sicnorp/domain/repositories/calls_repository.dart';
import 'package:sicnorp/features/call/ui/incoming_call_screen.dart';
import 'package:sicnorp/injection.dart';
import 'package:sicnorp/l10n/app_l10n.dart';
import 'package:sicnorp/main.dart';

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

  testWidgets('SicnorpApp стартует прямо со списком друзей',
      (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await configureDependencies();
    getIt<LocaleCubit>().restore();

    await tester.pumpWidget(const SicnorpApp());
    await tester.pumpAndSettle();

    // 6 мок-контактов на главном экране.
    expect(find.byType(ListTile), findsNWidgets(6));

    // Плашка офлайн-режима на месте.
    expect(find.text('OFFLINE DEMO'), findsOneWidget);
  });

  testWidgets('локализация: переключатель RU/EN меняет список друзей',
      (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await configureDependencies();
    final localeCubit = getIt<LocaleCubit>()..restore();

    await tester.pumpWidget(const SicnorpApp());
    await tester.pumpAndSettle();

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

    // Заглушки аудио-каналов: в тестах рингтон не играет по-настоящему.
    for (final channel in [
      const MethodChannel('xyz.luan/audioplayers'),
      const MethodChannel('xyz.luan/audioplayers.global'),
    ]) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'create' ? 'test-player' : null,
      );
    }

    SharedPreferences.setMockInitialValues({});
    await configureDependencies();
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

    // Контакт «набирает»: стартовала симуляция входящего вызова.
    expect(getIt<CallsRepository>().current.phase, CallPhase.dialing);

    // Через 1.2 с «абонент берёт трубку» — экран входящего вызова
    // с рингтоном, вибрацией и пультом хаоса.
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump();
    expect(getIt<CallsRepository>().current.phase, CallPhase.incoming);
    expect(find.byType(IncomingCallScreen), findsOneWidget);

    // Отклоняем: таймеры звонка (рингтон, вибрация) останавливаются.
    // Пульсация аватара бесконечна, поэтому дальше — только pump,
    // а не pumpAndSettle (он ждал бы вечно).
    await tester.tap(find.byIcon(Icons.call_end));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(getIt<CallsRepository>().current.phase, CallPhase.ended);
  });
}

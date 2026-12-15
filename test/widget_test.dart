import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sicnorp/injection.dart';
import 'package:sicnorp/l10n/app_l10n.dart';
import 'package:sicnorp/main.dart';

/// Дымовой тест офлайн-демо: приложение сразу показывает список
/// мок-контактов — без регистрации, входа и экрана настройки бэкенда.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    getIt.reset();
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
}

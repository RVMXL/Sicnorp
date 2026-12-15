import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/repositories/mock_calls_repository.dart';
import 'data/repositories/mock_friends_repository.dart';
import 'data/services/demo_audio_engine.dart';
import 'domain/repositories/calls_repository.dart';
import 'domain/repositories/friends_repository.dart';
import 'features/call/bloc/call_bloc.dart';
import 'l10n/app_l10n.dart';

final getIt = GetIt.instance;

/// DI офлайн-демо.
///
/// Точки подмены для форкнувших (прикрутить свой бэкенд):
///  * [FriendsRepository] — сейчас [MockFriendsRepository];
///  * [CallsRepository]  — сейчас [MockCallService] (симулятор звонков).
///
/// Регистрируйте здесь свои реализации с теми же интерфейсами — UI,
/// BLoC и экраны менять не нужно.
Future<void> configureDependencies() async {
  final prefs = await SharedPreferences.getInstance();

  final callService = MockCallService();
  final audioEngine = DemoAudioEngine();
  // Голос мок-актёра в активном разговоре: MockCallService просит движок
  // «сказать фразу» сразу после «Ответить» и раз в 8 секунд.
  callService.onCalleeSpeak = audioEngine.playCalleePhrase;

  getIt
    ..registerLazySingleton<SharedPreferences>(() => prefs)
    ..registerLazySingleton<LocaleCubit>(() => LocaleCubit(prefs))
    ..registerLazySingleton<FriendsRepository>(MockFriendsRepository.new)
    ..registerLazySingleton<CallsRepository>(() => callService)
    ..registerLazySingleton<DemoAudioEngine>(() => audioEngine)
    ..registerFactory<CallBloc>(() => CallBloc(getIt<CallsRepository>()));
}

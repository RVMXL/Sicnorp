import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/repositories/auth_repository_impl.dart';
import 'data/repositories/calls_repository_impl.dart';
import 'data/repositories/friends_repository_impl.dart';
import 'data/services/excuse_service.dart';
import 'data/services/sicnorp_audio_injector.dart';
import 'domain/entities/profile.dart';
import 'domain/repositories/auth_repository.dart';
import 'domain/repositories/calls_repository.dart';
import 'domain/repositories/friends_repository.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/call/bloc/call_bloc.dart';
import 'features/friends/bloc/friends_bloc.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  final prefs = await SharedPreferences.getInstance();
  getIt
    ..registerLazySingleton<SupabaseClient>(() => Supabase.instance.client)
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(getIt<SupabaseClient>(), prefs),
    )
    ..registerLazySingleton<FriendsRepository>(
      () => FriendsRepositoryImpl(getIt<SupabaseClient>()),
    )
    ..registerLazySingleton<CallsRepository>(
      () => CallsRepositoryImpl(getIt<SupabaseClient>()),
    )
    ..registerLazySingleton<ExcuseService>(
      () => ExcuseService(getIt<SupabaseClient>()),
    )
    ..registerLazySingleton<SicnorpAudioInjector>(SicnorpAudioInjector.new)
    ..registerLazySingleton<AuthBloc>(
      () => AuthBloc(getIt<AuthRepository>()),
    )
    ..registerFactoryParam<FriendsBloc, Profile, void>((profile, _) =>
        FriendsBloc(
          friendsRepository: getIt<FriendsRepository>(),
          authRepository: getIt<AuthRepository>(),
          profile: profile,
        ))
    ..registerFactoryParam<CallBloc, String, void>((myId, _) => CallBloc(
          callsRepository: getIt<CallsRepository>(),
          friendsRepository: getIt<FriendsRepository>(),
          injector: getIt<SicnorpAudioInjector>(),
          excuses: getIt<ExcuseService>(),
          myId: myId,
        ));
}

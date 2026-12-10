import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:ulin/core/network/api_client.dart';
import 'package:ulin/core/network/session_expired_notifier.dart';
import 'package:ulin/core/storage/token_storage.dart';
import 'package:ulin/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ulin/features/auth/data/datasources/google_auth_data_source.dart';
import 'package:ulin/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:ulin/features/auth/domain/repositories/auth_repository.dart';
import 'package:ulin/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ulin/features/auth/presentation/cubit/email_verification_cubit.dart';
import 'package:ulin/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:ulin/features/auth/presentation/cubit/register_cubit.dart';
import 'package:ulin/features/bottom_tabs/profile/data/datasources/profile_remote_data_source.dart';
import 'package:ulin/features/bottom_tabs/profile/data/repositories/profile_repository_impl.dart';
import 'package:ulin/features/bottom_tabs/profile/domain/repositories/profile_repository.dart';
import 'package:ulin/features/bottom_tabs/profile/presentation/cubit/profile_cubit.dart';
import 'package:persistent_bottom_nav_bar_v2/persistent_bottom_nav_bar_v2.dart'
    show PersistentTabController;
import 'package:ulin/features/explore/destination/presentation/cubit/saved_destinations_cubit.dart';

final GetIt getIt = GetIt.instance;

Future<void> setupDependencies() async {
  getIt.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(),
  );
  getIt.registerLazySingleton<TokenStorage>(() => TokenStorage(getIt()));
  getIt.registerLazySingleton<SessionExpiredNotifier>(
    () => SessionExpiredNotifier(),
  );
  getIt.registerLazySingleton<Dio>(() => createDio(getIt(), getIt()));

  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSource(getIt()),
  );
  getIt.registerLazySingleton<GoogleAuthDataSource>(
    () => GoogleAuthDataSource(),
  );
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(getIt(), getIt(), getIt()),
  );

  getIt.registerLazySingleton<ProfileRemoteDataSource>(
    () => ProfileRemoteDataSource(getIt()),
  );
  getIt.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(getIt()),
  );

  getIt.registerLazySingleton<AuthBloc>(() => AuthBloc(getIt(), getIt()));
  getIt.registerFactory<RegisterCubit>(() => RegisterCubit(getIt()));
  getIt.registerFactory<EmailVerificationCubit>(
    () => EmailVerificationCubit(getIt()),
  );
  getIt.registerFactory<PasswordResetCubit>(() => PasswordResetCubit(getIt()));
  getIt.registerFactory<ProfileCubit>(() => ProfileCubit(getIt()));

  getIt.registerLazySingleton<PersistentTabController>(
    () => PersistentTabController(initialIndex: 0),
  );

  getIt.registerLazySingleton<SavedDestinationsCubit>(
  () => SavedDestinationsCubit(),
);
}

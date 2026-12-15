import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:ulin/core/network/api_client.dart';
import 'package:ulin/core/network/session_expired_notifier.dart';
import 'package:ulin/core/storage/token_storage.dart';
import 'package:ulin/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:ulin/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:ulin/features/admin/domain/repositories/admin_repository.dart';
import 'package:ulin/features/admin/presentation/cubit/admin_summary_cubit.dart';
import 'package:ulin/features/admin/presentation/cubit/create_destination_cubit.dart';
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
import 'package:ulin/features/explore/destination/data/datasources/destination_remote_data_source.dart';
import 'package:ulin/features/explore/destination/data/repositories/destination_repository_impl.dart';
import 'package:ulin/features/explore/destination/domain/repositories/destination_repository.dart';
import 'package:ulin/features/explore/destination/presentation/cubit/destination_detail_cubit.dart';
import 'package:ulin/features/explore/destination/presentation/cubit/destination_list_cubit.dart';
import 'package:ulin/features/explore/destination/presentation/cubit/popular_details_cubit.dart';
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

  getIt.registerLazySingleton<DestinationRemoteDataSource>(
    () => DestinationRemoteDataSource(getIt()),
  );
  getIt.registerLazySingleton<DestinationRepository>(
    () => DestinationRepositoryImpl(getIt()),
  );
  getIt.registerFactory<DestinationListCubit>(
    () => DestinationListCubit(getIt()),
  );
  getIt.registerFactory<DestinationDetailCubit>(
    () => DestinationDetailCubit(getIt()),
  );

  getIt.registerLazySingleton<AdminRemoteDataSource>(
    () => AdminRemoteDataSource(getIt()),
  );
  getIt.registerLazySingleton<AdminRepository>(
    () => AdminRepositoryImpl(getIt()),
  );
  getIt.registerFactory<AdminSummaryCubit>(() => AdminSummaryCubit(getIt()));
  getIt.registerFactory<CreateDestinationCubit>(
    () => CreateDestinationCubit(getIt()),
  );
  getIt.registerFactory<PopularDetailsCubit>(
  () => PopularDetailsCubit(getIt()),
);
}

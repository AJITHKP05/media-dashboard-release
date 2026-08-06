import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../local/hive_service.dart';
import '../network/api_client.dart';

// Auth Imports
import '../../features/auth/data/datasources/auth_local_source.dart';
import '../../features/auth/data/datasources/auth_remote_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/manage_users_usecase.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';

// Ads Imports
import '../../features/ads/data/datasources/ads_local_source.dart';
import '../../features/ads/data/datasources/ads_remote_source.dart';
import '../../features/ads/data/repositories/ads_repository_impl.dart';
import '../../features/ads/data/repositories/ad_media_repository_impl.dart';
import '../../features/ads/domain/repositories/ad_media_repository.dart';
import '../../features/ads/domain/repositories/ads_repository.dart';
import '../../features/ads/domain/usecases/get_ads_usecase.dart';
import '../../features/ads/domain/usecases/manage_ads_usecase.dart';
import '../../features/ads/domain/usecases/upload_ad_media_usecase.dart';

// Dashboard Imports
import '../../features/dashboard/presentation/cubit/dashboard_cubit.dart';

// Admin Imports
import '../../features/admin/presentation/cubit/admin_ads_cubit.dart';
import '../../features/admin/presentation/cubit/admin_users_cubit.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // ==========================================
  // Core & Network Dependecies
  // ==========================================
  sl.registerLazySingleton<Dio>(() => Dio());
  sl.registerLazySingleton<ApiClient>(() => ApiClient(dio: sl<Dio>()));

  // Hive must be ready before any repository touches the cache.
  final hive = HiveService();
  await hive.init();
  sl.registerSingleton<HiveService>(hive);

  // ==========================================
  // Auth Feature (Firestore `users` collection)
  // ==========================================
  sl.registerLazySingleton<AuthRemoteSource>(() => AuthRemoteSourceImpl());
  sl.registerLazySingleton<AuthLocalSource>(
    () => AuthLocalSourceImpl(hive: sl<HiveService>()),
  );

  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteSource: sl<AuthRemoteSource>(),
      localSource: sl<AuthLocalSource>(),
      hive: sl<HiveService>(),
    ),
  );

  sl.registerLazySingleton<LoginUseCase>(
    () => LoginUseCase(repository: sl<AuthRepository>()),
  );
  sl.registerLazySingleton<ManageUsersUseCase>(
    () => ManageUsersUseCase(repository: sl<AuthRepository>()),
  );

  // A single AuthCubit backs the whole app so the session is shared.
  sl.registerLazySingleton<AuthCubit>(
    () => AuthCubit(
      loginUseCase: sl<LoginUseCase>(),
      authRepository: sl<AuthRepository>(),
    ),
  );

  // ==========================================
  // Ads Feature (Firestore `ads` collection + Hive cache)
  // ==========================================
  sl.registerLazySingleton<AdsRemoteSource>(() => AdsRemoteSourceImpl());
  sl.registerLazySingleton<AdsLocalSource>(
    () => AdsLocalSourceImpl(hive: sl<HiveService>()),
  );

  sl.registerLazySingleton<AdsRepository>(
    () => AdsRepositoryImpl(
      remoteSource: sl<AdsRemoteSource>(),
      localSource: sl<AdsLocalSource>(),
      hive: sl<HiveService>(),
    ),
  );

  sl.registerLazySingleton<GetAdsUseCase>(
    () => GetAdsUseCase(repository: sl<AdsRepository>()),
  );
  sl.registerLazySingleton<ManageAdsUseCase>(
    () => ManageAdsUseCase(repository: sl<AdsRepository>()),
  );

  // Firebase Storage uploads for image/video ads
  sl.registerLazySingleton<AdMediaRepository>(() => AdMediaRepositoryImpl());
  sl.registerLazySingleton<UploadAdMediaUseCase>(
    () => UploadAdMediaUseCase(repository: sl<AdMediaRepository>()),
  );

  // ==========================================
  // Presentation Cubits
  // ==========================================
  sl.registerFactory<DashboardCubit>(
    () => DashboardCubit(getAdsUseCase: sl<GetAdsUseCase>()),
  );

  sl.registerFactory<AdminAdsCubit>(
    () => AdminAdsCubit(
      getAdsUseCase: sl<GetAdsUseCase>(),
      manageAdsUseCase: sl<ManageAdsUseCase>(),
    ),
  );

  sl.registerFactory<AdminUsersCubit>(
    () => AdminUsersCubit(manageUsersUseCase: sl<ManageUsersUseCase>()),
  );
}

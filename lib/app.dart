import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'repositories/admin_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/cart_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/version_repository.dart';
import 'services/admin_service.dart';
import 'services/auth_service.dart';
import 'services/cart_service.dart';
import 'services/catalog_service.dart';
import 'services/profile_service.dart';
import 'services/version_service.dart';
import 'views/splash/splash_view.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.tokenStorage, this.dio, this.minAppVersion});

  /// Diisi hanya oleh tes untuk mengganti penyimpanan, jaringan, dan batas
  /// versi asli.
  final TokenStorage? tokenStorage;
  final Dio? dio;
  final String? minAppVersion;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      // Objek yang dipakai bersama seluruh aplikasi. Urutannya mengikuti
      // ketergantungan: core, lalu service, lalu repository.
      providers: [
        Provider<TokenStorage>(create: (_) => tokenStorage ?? TokenStorage()),
        Provider(
          create: (context) =>
              ApiClient(tokenStorage: context.read<TokenStorage>(), dio: dio),
        ),
        Provider(create: (context) => AuthService(context.read<ApiClient>())),
        Provider(
          create: (context) => CatalogService(context.read<ApiClient>()),
        ),
        Provider(
          create: (context) => ProfileService(context.read<ApiClient>()),
        ),
        Provider(create: (context) => CartService(context.read<ApiClient>())),
        Provider(create: (context) => AdminService(context.read<ApiClient>())),
        Provider(
          create: (context) =>
              CatalogRepository(context.read<CatalogService>()),
        ),
        Provider(
          create: (_) => VersionRepository(
            VersionService(),
            minimumVersion: minAppVersion ?? AppConfig.minAppVersion,
          ),
        ),
        ChangeNotifierProvider(
          create: (context) {
            final repository = AuthRepository(
              service: context.read<AuthService>(),
              tokenStorage: context.read<TokenStorage>(),
            );
            context.read<ApiClient>().onUnauthorized = repository.expireSession;
            return repository;
          },
        ),
        ChangeNotifierProvider(
          create: (context) => AdminRepository(
            service: context.read<AdminService>(),
            catalogRepository: context.read<CatalogRepository>(),
            authRepository: context.read<AuthRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => ProfileRepository(
            service: context.read<ProfileService>(),
            authRepository: context.read<AuthRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => CartRepository(
            service: context.read<CartService>(),
            authRepository: context.read<AuthRepository>(),
            catalogRepository: context.read<CatalogRepository>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const SplashView(),
      ),
    );
  }
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'repositories/auth_repository.dart';
import 'repositories/catalog_repository.dart';
import 'services/auth_service.dart';
import 'services/catalog_service.dart';
import 'views/auth/auth_gate.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.tokenStorage, this.dio});

  /// Diisi hanya oleh tes untuk mengganti penyimpanan dan jaringan asli.
  final TokenStorage? tokenStorage;
  final Dio? dio;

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
          create: (context) =>
              CatalogRepository(context.read<CatalogService>()),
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
      ],
      child: MaterialApp(
        title: 'Mola Store',
        theme: AppTheme.light,
        home: const AuthGate(),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../repositories/auth_repository.dart';
import '../../viewmodels/session_view_model.dart';
import '../home/home_view.dart';
import 'login_view.dart';

/// Halaman akar: memilih tampilan sesuai status login.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          SessionViewModel(context.read<AuthRepository>())..restore(),
      child: Consumer<SessionViewModel>(
        builder: (context, viewModel, _) {
          if (viewModel.isLoggedIn) return const HomeView();
          if (viewModel.isLoading) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (viewModel.errorMessage case final message?) {
            return _RestoreFailed(
              message: message,
              onRetry: viewModel.restore,
              onLogout: viewModel.logout,
            );
          }
          return const LoginView();
        },
      ),
    );
  }
}

/// Ada token tersimpan tetapi sesi belum bisa diperiksa.
class _RestoreFailed extends StatelessWidget {
  const _RestoreFailed({
    required this.message,
    required this.onRetry,
    required this.onLogout,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: .min,
            spacing: 12,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              Text(message, textAlign: .center),
              FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
              TextButton(onPressed: onLogout, child: const Text('Keluar')),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../repositories/auth_repository.dart';
import '../../viewmodels/session_view_model.dart';
import '../home/home_view.dart';
import 'login_view.dart';

/// Memilih tampilan sesuai status login. Sesi sudah diperiksa oleh
/// `SplashView` sebelum halaman ini dibuka.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => SessionViewModel(context.read<AuthRepository>()),
      child: Consumer<SessionViewModel>(
        builder: (context, viewModel, _) =>
            viewModel.isLoggedIn ? const HomeView() : const LoginView(),
      ),
    );
  }
}

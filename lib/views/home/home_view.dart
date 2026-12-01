import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../repositories/auth_repository.dart';
import '../../viewmodels/home_view_model.dart';

/// Halaman setelah login. Untuk saat ini menampilkan data akun dan logout.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => HomeViewModel(context.read<AuthRepository>()),
      child: const _HomeContent(),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<HomeViewModel>();
    final user = viewModel.user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.inversePrimary,
        title: const Text('Mola Store'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: viewModel.isLoading ? null : viewModel.logout,
          ),
        ],
      ),
      body: Center(
        child: viewModel.isLoading
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: .min,
                  spacing: 8,
                  children: [
                    if (viewModel.errorMessage case final message?)
                      Text(
                        message,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    Text(
                      'Halo, ${user?.name ?? ''}',
                      style: theme.textTheme.headlineSmall,
                      textAlign: .center,
                    ),
                    Text(user?.email ?? ''),
                  ],
                ),
              ),
      ),
    );
  }
}

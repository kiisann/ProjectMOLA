import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/version_repository.dart';
import '../../viewmodels/splash_view_model.dart';
import '../auth/auth_gate.dart';
import '../widgets/app_logo.dart';

/// Halaman pertama saat aplikasi dibuka. Memeriksa versi aplikasi dan sesi
/// login, lalu pindah ke `AuthGate`.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => SplashViewModel(
        versionRepository: context.read<VersionRepository>(),
        authRepository: context.read<AuthRepository>(),
      )..start(),
      child: const _SplashContent(),
    );
  }
}

class _SplashContent extends StatefulWidget {
  const _SplashContent();

  @override
  State<_SplashContent> createState() => _SplashContentState();
}

class _SplashContentState extends State<_SplashContent> {
  late final SplashViewModel _viewModel;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<SplashViewModel>();
    _viewModel.addListener(_openAppWhenReady);
  }

  @override
  void dispose() {
    _viewModel.removeListener(_openAppWhenReady);
    super.dispose();
  }

  void _openAppWhenReady() {
    if (!_viewModel.isReady || _navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => const AuthGate(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SplashViewModel>();

    final Widget status;
    if (viewModel.isUpdateRequired) {
      status = _UpdateRequired(
        current: viewModel.appVersion ?? '-',
        minimum: viewModel.minimumVersion ?? '-',
      );
    } else if (!viewModel.isLoading && viewModel.errorMessage != null) {
      status = _CheckFailed(
        message: viewModel.errorMessage!,
        onRetry: viewModel.retry,
        onLogout: viewModel.logout,
      );
    } else {
      status = _Checking(step: viewModel.step);
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        // SizedBox selebar layar supaya Column tidak menempel di kiri:
        // body Scaffold memberi batas lebar yang longgar.
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Logo dan status berada tepat di tengah layar. Bisa digulir
                // bila layar terlalu pendek, misalnya HP dalam posisi miring.
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 40,
                          children: [
                            const _Brand(),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              child: status,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Text(
                  viewModel.appVersion == null
                      ? ' '
                      : 'Versi ${viewModel.appVersion}',
                  style: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      spacing: 16,
      children: [
        const AppLogo(size: 96),
        Text(
          AppConfig.appName,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          'Belanja mudah, cepat, dan aman',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _Checking extends StatelessWidget {
  const _Checking({required this.step});

  final SplashStep step;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('checking'),
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        const SizedBox.square(
          dimension: 28,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
        Text(switch (step) {
          SplashStep.version => 'Memeriksa versi aplikasi…',
          SplashStep.session => 'Memeriksa sesi login…',
        }, style: const TextStyle(color: AppColors.textSecondary)),
      ],
    );
  }
}

/// Versi terpasang lebih rendah dari batas minimum.
class _UpdateRequired extends StatelessWidget {
  const _UpdateRequired({required this.current, required this.minimum});

  final String current;
  final String minimum;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('update'),
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        const Icon(Icons.system_update, size: 40, color: AppColors.primary),
        const Text(
          'Pembaruan diperlukan',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          'Versi $current sudah tidak didukung. Perbarui aplikasi ke versi '
          '$minimum atau yang lebih baru untuk melanjutkan.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// Ada token tersimpan tetapi sesi belum bisa diperiksa, misalnya karena
/// tidak ada internet.
class _CheckFailed extends StatelessWidget {
  const _CheckFailed({
    required this.message,
    required this.onRetry,
    required this.onLogout,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('failed'),
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        const Icon(Icons.cloud_off, size: 40, color: AppColors.textSecondary),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        TextButton(onPressed: onLogout, child: const Text('Keluar')),
      ],
    );
  }
}

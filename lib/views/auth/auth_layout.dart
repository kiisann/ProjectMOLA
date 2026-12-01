import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/brand_backdrop.dart';

/// Kerangka halaman login dan daftar: header gradasi dengan logo, lalu kartu
/// putih berisi form yang sedikit menimpa header.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.headline,
    required this.tagline,
    required this.cardTitle,
    required this.cardSubtitle,
    required this.children,
    this.footer,
    this.showBack = false,
  });

  final String headline;
  final String tagline;
  final String cardTitle;
  final String cardSubtitle;
  final List<Widget> children;
  final Widget? footer;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Layar pendek (HP miring, jendela kecil): header dipadatkan.
    final isCompact = MediaQuery.sizeOf(context).height < 640;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 340,
            child: BrandBackdrop(bottomRadius: 40),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: showBack ? 48 : (isCompact ? 8 : 32),
                        child: showBack
                            ? const Align(
                                alignment: Alignment.centerLeft,
                                child: BackButton(color: Colors.white),
                              )
                            : null,
                      ),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 24,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: AppLogo(size: isCompact ? 40 : 56),
                        ),
                      ),
                      SizedBox(height: isCompact ? 10 : 16),
                      Text(
                        headline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tagline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      SizedBox(height: isCompact ? 18 : 28),
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: AppColors.softShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 16,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 4,
                              children: [
                                Text(
                                  cardTitle,
                                  style: theme.textTheme.titleLarge,
                                ),
                                Text(
                                  cardSubtitle,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            ...children,
                          ],
                        ),
                      ),
                      if (footer != null) ...[
                        const SizedBox(height: 12),
                        footer!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

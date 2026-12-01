import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Latar gradasi khas aplikasi dengan lingkaran dekoratif samar. Dipakai di
/// header halaman login, katalog, dan profil.
class BrandBackdrop extends StatelessWidget {
  const BrandBackdrop({super.key, this.bottomRadius = 32, this.child});

  final double bottomRadius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        bottom: Radius.circular(bottomRadius),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
        child: Stack(
          children: [
            const Positioned(top: -60, right: -40, child: _Bubble(size: 200)),
            const Positioned(bottom: -70, left: -50, child: _Bubble(size: 180)),
            const Positioned(top: 40, left: 120, child: _Bubble(size: 36)),
            ?child,
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.08),
      ),
    );
  }
}

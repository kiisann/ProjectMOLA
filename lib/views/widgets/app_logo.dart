import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';

/// Logo aplikasi yang dipakai di semua tampilan.
///
/// Gambarnya diambil dari `assets/branding/logo.png`. Untuk mengganti logo,
/// cukup timpa file itu. Logo dengan ukuran atau rasio apa pun dimasukkan ke
/// kotak [size] x [size] tanpa terpotong atau gepeng. Untuk layar pembuka
/// Android/iOS, jalankan juga `dart run tool/generate_logo.dart`.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  static const String assetPath = 'assets/branding/logo.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    // Gambar besar diperkecil saat dibaca supaya hemat memori.
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).ceil();
    return SizedBox.square(
      dimension: size,
      child: Image(
        image: ResizeImage(
          const AssetImage(assetPath),
          width: pixels,
          height: pixels,
          policy: ResizeImagePolicy.fit,
        ),
        fit: BoxFit.contain,
        semanticLabel: 'Logo ${AppConfig.appName}',
        // Bila file logo hilang atau rusak, tampilan tetap rapi.
        errorBuilder: (_, _, _) => _FallbackLogo(size: size),
      ),
    );
  }
}

class _FallbackLogo extends StatelessWidget {
  const _FallbackLogo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(size * 28 / 96),
      ),
      child: Icon(
        Icons.shopping_bag_outlined,
        size: size / 2,
        color: Colors.white,
      ),
    );
  }
}

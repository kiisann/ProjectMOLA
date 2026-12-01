import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Foto profil bulat. Bila belum ada foto atau gagal dimuat, menampilkan
/// huruf pertama nama.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.radius = 44,
  });

  final String name;
  final String? imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initial = Container(
      color: AppColors.primarySoft,
      alignment: Alignment.center,
      child: Text(
        name.trim().isEmpty ? 'M' : name.trim()[0].toUpperCase(),
        style: TextStyle(
          fontSize: radius * 0.8,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );

    return SizedBox.square(
      dimension: radius * 2,
      child: ClipOval(
        child: imageUrl == null
            ? initial
            : Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                // Server storage tidak mengirim header CORS, jadi di web
                // gambar dimuat lewat elemen <img> bila cara biasa ditolak.
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : const ColoredBox(color: AppColors.surfaceMuted),
                errorBuilder: (_, error, _) {
                  debugPrint('Foto profil gagal dimuat ($imageUrl): $error');
                  return initial;
                },
              ),
      ),
    );
  }
}

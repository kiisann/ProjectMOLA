import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/profile.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../viewmodels/profile_view_model.dart';
import '../widgets/user_avatar.dart';
import 'edit_profile_view.dart';

/// Tab Profil: data akun, data diri, foto profil, dan logout.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ProfileViewModel(
        repository: context.read<ProfileRepository>(),
        authRepository: context.read<AuthRepository>(),
      )..load(),
      child: const _ProfileContent(),
    );
  }
}

enum _AvatarAction { camera, gallery, delete }

class _ProfileContent extends StatelessWidget {
  const _ProfileContent();

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openEdit(BuildContext context) async {
    final viewModel = context.read<ProfileViewModel>();
    final user = viewModel.user;
    if (user == null) return;

    final result = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => EditProfileView(
          initial: UserProfile(user: user, profile: viewModel.profile),
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    viewModel.replace(result);
    _showMessage(context, 'Profil berhasil diperbarui.');
  }

  Future<void> _changeAvatar(BuildContext context) async {
    final viewModel = context.read<ProfileViewModel>();
    final action = await showModalBottomSheet<_AvatarAction>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(context, _AvatarAction.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, _AvatarAction.gallery),
            ),
            if (viewModel.profile.hasAvatar)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.danger,
                ),
                title: const Text(
                  'Hapus foto',
                  style: TextStyle(color: AppColors.danger),
                ),
                onTap: () => Navigator.pop(context, _AvatarAction.delete),
              ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;

    switch (action) {
      case _AvatarAction.camera:
        await _pickAndUpload(context, ImageSource.camera);
      case _AvatarAction.gallery:
        await _pickAndUpload(context, ImageSource.gallery);
      case _AvatarAction.delete:
        await _deleteAvatar(context);
    }
  }

  Future<void> _pickAndUpload(BuildContext context, ImageSource source) async {
    final viewModel = context.read<ProfileViewModel>();
    final XFile? file;
    try {
      // Dikecilkan dulu supaya tidak melewati batas 2 MB.
      file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
    } on PlatformException {
      if (context.mounted) {
        _showMessage(context, 'Tidak bisa membuka kamera atau galeri.');
      }
      return;
    }
    if (file == null) return;

    final success = await viewModel.uploadAvatar(await file.readAsBytes());
    if (!context.mounted) return;
    _showMessage(
      context,
      success
          ? 'Foto profil berhasil diperbarui.'
          : viewModel.errorMessage ?? 'Gagal mengunggah foto.',
    );
  }

  Future<void> _deleteAvatar(BuildContext context) async {
    final viewModel = context.read<ProfileViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus foto profil?'),
        content: const Text('Foto akan diganti dengan inisial nama.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final success = await viewModel.deleteAvatar();
    if (!context.mounted) return;
    _showMessage(
      context,
      success
          ? 'Foto profil berhasil dihapus.'
          : viewModel.errorMessage ?? 'Gagal menghapus foto.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProfileViewModel>();
    final user = viewModel.user;
    final profile = viewModel.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: viewModel.isLoading ? null : viewModel.logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Header(
              name: user?.name ?? '',
              email: user?.email ?? '',
              avatarUrl: profile.avatarUrl,
              isAvatarBusy: viewModel.isAvatarBusy,
              onChangeAvatar: viewModel.hasLoaded && !viewModel.isLoading
                  ? () => _changeAvatar(context)
                  : null,
            ),
            const SizedBox(height: 16),
            if (!viewModel.hasLoaded)
              _LoadState(
                isLoading: viewModel.isLoading,
                message: viewModel.errorMessage,
                onRetry: viewModel.load,
              )
            else ...[
              _Section(
                title: 'Informasi Akun',
                rows: [('Email', user?.email), ('Nomor telepon', user?.phone)],
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Data Diri',
                rows: [
                  ('Nama lengkap', profile.fullName),
                  ('Jenis kelamin', profile.gender?.label),
                  (
                    'Tanggal lahir',
                    profile.birthDate == null
                        ? null
                        : Formatters.date(profile.birthDate!),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Alamat',
                rows: [
                  ('Alamat', profile.address),
                  ('Kota', profile.city),
                  ('Provinsi', profile.province),
                  ('Kode pos', profile.postalCode),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: viewModel.isLoading
                    ? null
                    : () => _openEdit(context),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Profil'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.email,
    required this.avatarUrl,
    required this.isAvatarBusy,
    required this.onChangeAvatar,
  });

  final String name;
  final String email;
  final String? avatarUrl;
  final bool isAvatarBusy;
  final VoidCallback? onChangeAvatar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      spacing: 4,
      children: [
        Stack(
          children: [
            UserAvatar(name: name, imageUrl: avatarUrl),
            if (isAvatarBusy)
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: IconButton.filled(
                tooltip: 'Ubah foto profil',
                onPressed: onChangeAvatar,
                iconSize: 18,
                constraints: const BoxConstraints.tightFor(
                  width: 34,
                  height: 34,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.photo_camera_outlined),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          name,
          key: const Key('profile_header_name'),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        Text(email, style: const TextStyle(color: AppColors.textSecondary)),
      ],
    );
  }
}

/// Memuat profil pertama kali, atau gagal memuatnya.
class _LoadState extends StatelessWidget {
  const _LoadState({
    required this.isLoading,
    required this.message,
    required this.onRetry,
  });

  final bool isLoading;
  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading || message == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          spacing: 8,
          children: [
            Text(
              message!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.danger),
            ),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<(String label, String? value)> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        label,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        value ?? '-',
                        textAlign: TextAlign.end,
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

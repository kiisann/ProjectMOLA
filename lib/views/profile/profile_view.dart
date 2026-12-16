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
import '../auth/login_view.dart';
import '../widgets/brand_backdrop.dart';
import '../widgets/empty_state.dart';
import '../widgets/message_banner.dart';
import '../widgets/user_avatar.dart';
import 'edit_profile_view.dart';

typedef AvatarPicker = Future<Uint8List?> Function(ImageSource source);

class ProfileView extends StatelessWidget {
  const ProfileView({super.key, this.pickAvatar});

  final AvatarPicker? pickAvatar;

  @override
  Widget build(BuildContext context) {
    final userId = context.select<AuthRepository, int?>(
      (auth) => auth.currentUser?.id,
    );
    if (userId == null) {
      return const _GuestProfileView();
    }
    return ChangeNotifierProvider(
      key: ValueKey(userId),
      create: (context) => ProfileViewModel(
        repository: context.read<ProfileRepository>(),
        authRepository: context.read<AuthRepository>(),
      )..load(),
      child: _ProfileContent(pickAvatar: pickAvatar),
    );
  }
}

class _GuestProfileView extends StatelessWidget {
  const _GuestProfileView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: EmptyState(
        icon: Icons.person_outline_rounded,
        title: 'Belum masuk akun',
        message:
            'Masuk untuk melihat profil, mengelola alamat, dan menambahkan '
            'produk ke keranjang.',
        action: FilledButton.icon(
          onPressed: () => LoginView.open(context),
          icon: const Icon(Icons.login_rounded),
          label: const Text('Masuk'),
        ),
      ),
    );
  }
}

enum _AvatarAction { camera, gallery, delete }

enum _AvatarPreviewAction { confirm, repick, cancel }

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({this.pickAvatar});

  final AvatarPicker? pickAvatar;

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
    final Uint8List? bytes;
    if (pickAvatar != null) {
      bytes = await pickAvatar!(source);
    } else {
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
      bytes = file == null ? null : await file.readAsBytes();
    }
    if (bytes == null || !context.mounted) return;

    final validationError = viewModel.validateAvatar(bytes);
    if (validationError != null) {
      _showMessage(context, validationError);
      return;
    }

    final action = await _confirmAvatarPreview(context, bytes);
    if (!context.mounted) return;
    if (action == _AvatarPreviewAction.repick) {
      await _changeAvatar(context);
      return;
    }
    if (action != _AvatarPreviewAction.confirm) return;

    final success = await viewModel.uploadAvatar(bytes);
    if (!context.mounted) return;
    _showMessage(
      context,
      success
          ? 'Foto profil berhasil diperbarui.'
          : viewModel.errorMessage ?? 'Gagal mengunggah foto.',
    );
  }

  Future<_AvatarPreviewAction?> _confirmAvatarPreview(
    BuildContext context,
    Uint8List bytes,
  ) {
    return showModalBottomSheet<_AvatarPreviewAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AvatarPreviewSheet(bytes: bytes),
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

  Future<void> _confirmLogout(BuildContext context) async {
    final viewModel = context.read<ProfileViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu harus masuk kembali untuk mengakses profil dan keranjang '
          'belanja.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await viewModel.logout();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProfileViewModel>();
    final user = viewModel.user;
    final profile = viewModel.profile;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _Header(
              name: user?.name ?? '',
              email: user?.email ?? '',
              avatarUrl: profile.avatarUrl,
              isAdmin: user?.isAdmin ?? false,
              isAvatarBusy: viewModel.isAvatarBusy,
              onChangeAvatar: viewModel.hasLoaded && !viewModel.isLoading
                  ? () => _changeAvatar(context)
                  : null,
              onEdit: viewModel.hasLoaded && !viewModel.isLoading
                  ? () => _openEdit(context)
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  if (!viewModel.hasLoaded)
                    _LoadState(
                      isLoading: viewModel.isLoading,
                      message: viewModel.errorMessage,
                      onRetry: viewModel.load,
                    )
                  else ...[
                    _Section(
                      title: 'Informasi Akun',
                      icon: Icons.verified_user_outlined,
                      rows: [
                        (Icons.mail_outline_rounded, 'Email', user?.email),
                        (Icons.phone_outlined, 'Nomor telepon', user?.phone),
                        if (user?.isAdmin ?? false)
                          (
                            Icons.admin_panel_settings_outlined,
                            'Peran',
                            'Administrator',
                          ),
                      ],
                    ),
                    _Section(
                      title: 'Data Diri',
                      icon: Icons.badge_outlined,
                      rows: [
                        (
                          Icons.person_outline_rounded,
                          'Nama lengkap',
                          profile.fullName,
                        ),
                        (
                          Icons.wc_rounded,
                          'Jenis kelamin',
                          profile.gender?.label,
                        ),
                        (
                          Icons.cake_outlined,
                          'Tanggal lahir',
                          profile.birthDate == null
                              ? null
                              : Formatters.date(profile.birthDate!),
                        ),
                      ],
                    ),
                    _Section(
                      title: 'Alamat',
                      icon: Icons.location_on_outlined,
                      rows: [
                        (Icons.home_outlined, 'Alamat', profile.address),
                        (Icons.location_city_outlined, 'Kota', profile.city),
                        (Icons.map_outlined, 'Provinsi', profile.province),
                        (
                          Icons.markunread_mailbox_outlined,
                          'Kode pos',
                          profile.postalCode,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    FilledButton.icon(
                      onPressed: viewModel.isLoading
                          ? null
                          : () => _openEdit(context),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Profil'),
                    ),
                  ],
                  if (viewModel.hasLoaded || !viewModel.isLoading)
                    OutlinedButton.icon(
                      key: const Key('profile_logout_button'),
                      onPressed: viewModel.isLoading
                          ? null
                          : () => _confirmLogout(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        foregroundColor: AppColors.danger,
                        backgroundColor: AppColors.dangerSoft,
                        side: BorderSide(
                          color: AppColors.danger.withValues(alpha: 0.3),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Logout'),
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

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.email,
    required this.avatarUrl,
    this.isAdmin = false,
    required this.isAvatarBusy,
    required this.onChangeAvatar,
    required this.onEdit,
  });

  final String name;
  final String email;
  final String? avatarUrl;
  final bool isAdmin;
  final bool isAvatarBusy;
  final VoidCallback? onChangeAvatar;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BrandBackdrop(
      bottomRadius: 36,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top + 8,
          8,
          28,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Profil',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit profil',
                  color: Colors.white,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Stack(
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
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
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
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              name,
              key: const Key('profile_header_name'),
              style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                email,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (isAdmin) ...[
              const SizedBox(height: 8),
              Container(
                key: const Key('profile_admin_badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Icon(
                      Icons.admin_panel_settings_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    Text(
                      'Admin',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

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
    return Column(
      spacing: 8,
      children: [
        MessageBanner(message: message!),
        TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.rows});

  final String title;
  final IconData icon;
  final List<(IconData icon, String label, String? value)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              Text(title, style: theme.textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 6),
          for (final (index, (rowIcon, label, value)) in rows.indexed) ...[
            if (index > 0) const Divider(indent: 50),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                spacing: 14,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      rowIcon,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          value ?? 'Belum diisi',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: value == null
                                ? FontWeight.w500
                                : FontWeight.w700,
                            color: value == null
                                ? AppColors.textHint
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AvatarPreviewSheet extends StatelessWidget {
  const _AvatarPreviewSheet({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Pratinjau Foto Profil',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Tutup',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceMuted,
                    foregroundColor: AppColors.textSecondary,
                  ),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () =>
                      Navigator.pop(context, _AvatarPreviewAction.cancel),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppColors.softShadow,
                    ),
                    child: SizedBox.square(
                      dimension: 180,
                      child: ClipOval(
                        child: Image.memory(
                          bytes,
                          key: const Key('avatar_preview_image'),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: AppColors.surfaceMuted,
                            child: Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 48,
                                color: AppColors.textHint,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    'Begini tampilan foto profilmu nanti.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.pop(context, _AvatarPreviewAction.repick),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Pilih foto lain'),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              16 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.pop(context, _AvatarPreviewAction.cancel),
                    child: const Text('Batal'),
                  ),
                ),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () =>
                        Navigator.pop(context, _AvatarPreviewAction.confirm),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: const Text('Gunakan Foto'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

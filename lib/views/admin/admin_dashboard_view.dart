import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/activity_history.dart';
import '../../models/product.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../viewmodels/admin_dashboard_view_model.dart';
import '../widgets/brand_backdrop.dart';
import '../widgets/empty_state.dart';
import '../widgets/message_banner.dart';
import '../widgets/user_avatar.dart';
import 'admin_product_form_view.dart';

/// Halaman ringkasan untuk role Admin.
class AdminDashboardView extends StatelessWidget {
  const AdminDashboardView({super.key, required this.onNavigateTab});

  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final userId = context.select<AuthRepository, int?>(
      (auth) => auth.currentUser?.id,
    );
    return ChangeNotifierProvider(
      key: ValueKey(userId),
      create: (context) =>
          AdminDashboardViewModel(context.read<AdminRepository>())..load(),
      child: _DashboardBody(onNavigateTab: onNavigateTab),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({required this.onNavigateTab});

  final ValueChanged<int> onNavigateTab;

  Future<void> _openEditProduct(BuildContext context, Product product) async {
    final viewModel = context.read<AdminDashboardViewModel>();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminProductFormView(
          product: product,
          categories: viewModel.categories,
        ),
      ),
    );
    if (saved != true || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Produk berhasil diperbarui.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminDashboardViewModel>();
    final userName = context.select<AuthRepository, String?>(
      (auth) => auth.currentUser?.name,
    );
    final avatarUrl = context.select<ProfileRepository, String?>(
      (profile) => profile.current?.profile.avatarUrl,
    );

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: viewModel.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            _DashboardHeader(
              name: userName ?? 'Admin',
              avatarUrl: avatarUrl,
              onOpenProfile: () => onNavigateTab(4),
            ),
            if (viewModel.isLoading && viewModel.hasLoaded)
              const LinearProgressIndicator(minHeight: 2),
            if (viewModel.isLoading && !viewModel.hasLoaded)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (viewModel.errorMessage != null && !viewModel.hasLoaded)
              Padding(
                padding: const EdgeInsets.all(16),
                child: EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Gagal memuat dashboard',
                  message: viewModel.errorMessage,
                  isError: true,
                  action: FilledButton.icon(
                    onPressed: viewModel.refresh,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba lagi'),
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    if (viewModel.errorMessage case final message?)
                      MessageBanner(message: message),
                    Column(
                      spacing: 12,
                      children: [
                        Row(
                          spacing: 12,
                          children: [
                            Expanded(
                              child: _StatCard(
                                icon: Icons.inventory_2_outlined,
                                label: 'Total Produk',
                                value: '${viewModel.totalProducts}',
                                color: AppColors.primary,
                                softColor: AppColors.primarySoft,
                                onTap: () => onNavigateTab(1),
                              ),
                            ),
                            Expanded(
                              child: _StatCard(
                                icon: Icons.category_outlined,
                                label: 'Total Kategori',
                                value: '${viewModel.totalCategories}',
                                color: AppColors.secondary,
                                softColor: const Color(0xFFF3E8FF),
                                onTap: () => onNavigateTab(2),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          spacing: 12,
                          children: [
                            Expanded(
                              child: _StatCard(
                                icon: Icons.warning_amber_rounded,
                                label: 'Stok Menipis',
                                value: '${viewModel.lowStockCount}',
                                subtitle: viewModel.outOfStockCount > 0
                                    ? '${viewModel.outOfStockCount} habis'
                                    : null,
                                subtitleColor: AppColors.danger,
                                color: AppColors.warning,
                                softColor: const Color(0xFFFEF3C7),
                                onTap: () => onNavigateTab(1),
                              ),
                            ),
                            Expanded(
                              child: _StatCard(
                                icon: Icons.notifications_active_outlined,
                                label: 'Notifikasi Baru',
                                value: viewModel.hasLoadedNotifications
                                    ? '${viewModel.unreadNotifications}'
                                    : (viewModel.notificationsError != null
                                          ? '-'
                                          : '0'),
                                subtitle: viewModel.notificationsError != null
                                    ? 'Gagal memuat'
                                    : null,
                                subtitleColor: AppColors.danger,
                                color: AppColors.success,
                                softColor: AppColors.successSoft,
                                onTap: () => onNavigateTab(3),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    _SectionCard(
                      title: 'Stok Perlu Perhatian',
                      icon: Icons.production_quantity_limits_rounded,
                      trailing: TextButton(
                        onPressed: () => onNavigateTab(1),
                        child: const Text('Kelola'),
                      ),
                      child: viewModel.lowStockProducts.isEmpty
                          ? const _MutedNote('Semua stok produk masih aman.')
                          : Column(
                              spacing: 6,
                              children: [
                                for (final product
                                    in viewModel.lowStockProducts.take(5))
                                  Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      key: Key(
                                        'dashboard_low_stock_${product.id}',
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () =>
                                          _openEditProduct(context, product),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                        ),
                                        child: Row(
                                          spacing: 10,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    product.name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: Theme.of(
                                                      context,
                                                    ).textTheme.titleSmall,
                                                  ),
                                                  Text(
                                                    Formatters.rupiah(
                                                      product.price,
                                                    ),
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                          color: AppColors
                                                              .textSecondary,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: product.stock <= 0
                                                    ? AppColors.dangerSoft
                                                    : const Color(0xFFFEF3C7),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                product.stock <= 0
                                                    ? 'Habis'
                                                    : 'Sisa ${product.stock}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: product.stock <= 0
                                                      ? AppColors.danger
                                                      : const Color(0xFFB45309),
                                                ),
                                              ),
                                            ),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                              size: 18,
                                              color: AppColors.textHint,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    _SectionCard(
                      title: 'Aktivitas Terbaru',
                      icon: Icons.history_rounded,
                      trailing: TextButton(
                        onPressed: () => onNavigateTab(3),
                        child: const Text('Lihat semua'),
                      ),
                      child: _buildHistoriesContent(context, viewModel),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoriesContent(
    BuildContext context,
    AdminDashboardViewModel viewModel,
  ) {
    final historiesError = viewModel.historiesError;
    final histories = viewModel.recentHistories;

    if (historiesError != null && histories.isEmpty) {
      return MessageBanner(message: historiesError);
    }

    if (histories.isEmpty) {
      return const _MutedNote('Belum ada riwayat aktivitas.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (historiesError != null) MessageBanner(message: historiesError),
        for (final history in histories)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      history.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      history.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (_historyMeta(history) case final meta
                        when meta.isNotEmpty)
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textHint,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  String _historyMeta(ActivityHistory history) {
    final parts = <String>[
      if (history.actor != null) history.actor!,
      if (history.createdAt != null) Formatters.date(history.createdAt!),
    ];
    return parts.join(' · ');
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.name,
    required this.avatarUrl,
    required this.onOpenProfile,
  });

  final String name;
  final String? avatarUrl;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trimmed = name.trim();
    final firstName = trimmed.isEmpty
        ? ''
        : trimmed.split(RegExp(r'\s+')).first;
    return BrandBackdrop(
      bottomRadius: 32,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top + 16,
          20,
          24,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Panel Admin',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    firstName.isEmpty ? 'Halo!' : 'Halo, $firstName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Pantau produk, kategori, dan aktivitas toko.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            Tooltip(
              message: 'Buka profil',
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onOpenProfile,
                  child: Padding(
                    padding: const EdgeInsets.all(2.5),
                    child: UserAvatar(
                      name: name,
                      imageUrl: avatarUrl,
                      radius: 22,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.softColor,
    required this.onTap,
    this.subtitle,
    this.subtitleColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color softColor;
  final VoidCallback onTap;
  final String? subtitle;
  final Color? subtitleColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: softColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: 8,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (subtitle != null)
                    Flexible(
                      child: Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: subtitleColor ?? AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
              ?trailing,
            ],
          ),
          child,
        ],
      ),
    );
  }
}

class _MutedNote extends StatelessWidget {
  const _MutedNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
    );
  }
}

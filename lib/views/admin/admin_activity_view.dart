import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/activity_history.dart';
import '../../models/admin_notification.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/auth_repository.dart';
import '../../viewmodels/admin_activity_view_model.dart';
import '../auth/login_view.dart';
import '../widgets/empty_state.dart';
import '../widgets/message_banner.dart';

/// Halaman aktivitas pengguna (admin & pelanggan): tab Notifikasi dan tab
/// Riwayat, atau ajakan masuk untuk tamu.
class AdminActivityView extends StatelessWidget {
  const AdminActivityView({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = context.select<AuthRepository, int?>(
      (auth) => auth.currentUser?.id,
    );
    if (userId == null) {
      return const _GuestActivityView();
    }
    return ChangeNotifierProvider(
      key: ValueKey(userId),
      create: (context) =>
          AdminActivityViewModel(context.read<AdminRepository>())..init(),
      child: const _AdminActivityBody(),
    );
  }
}

class _GuestActivityView extends StatelessWidget {
  const _GuestActivityView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aktivitas')),
      body: EmptyState(
        icon: Icons.notifications_none_rounded,
        title: 'Masuk untuk lihat aktivitas',
        message:
            'Silakan masuk ke akunmu untuk melihat notifikasi promo, informasi '
            'pesanan, dan riwayat aktivitas.',
        action: FilledButton.icon(
          onPressed: () => LoginView.open(
            context,
            subtitle:
                'Masuk dulu untuk melihat notifikasi dan riwayat aktivitasmu.',
          ),
          icon: const Icon(Icons.login_rounded),
          label: const Text('Masuk'),
        ),
      ),
    );
  }
}

class _AdminActivityBody extends StatelessWidget {
  const _AdminActivityBody();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Aktivitas'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Notifikasi'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_NotificationsTab(), _HistoriesTab()],
        ),
      ),
    );
  }
}

class _NotificationsTab extends StatelessWidget {
  const _NotificationsTab();

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminActivityViewModel>();
    final filters = <(String, bool?)>[
      ('Semua', null),
      ('Belum dibaca', false),
      ('Sudah dibaca', true),
    ];

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final (label, value) = filters[index];
              final selected = viewModel.notificationFilter == value;
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) => viewModel.setNotificationFilter(value),
                side: BorderSide(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  fontSize: 13,
                ),
              );
            },
          ),
        ),
        if (viewModel.isLoadingNotifications &&
            viewModel.notifications.isNotEmpty)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(child: _buildList(viewModel)),
      ],
    );
  }

  Widget _buildList(AdminActivityViewModel viewModel) {
    if (viewModel.isLoadingNotifications && viewModel.notifications.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.notificationsError case final message?
        when viewModel.notifications.isEmpty) {
      return _RefreshableEmptyState(
        onRefresh: viewModel.loadNotifications,
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Gagal memuat notifikasi',
          message: message,
          isError: true,
          action: FilledButton.icon(
            onPressed: viewModel.loadNotifications,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
        ),
      );
    }

    if (viewModel.notifications.isEmpty) {
      return _RefreshableEmptyState(
        onRefresh: viewModel.loadNotifications,
        child: const EmptyState(
          icon: Icons.notifications_none_rounded,
          title: 'Tidak ada notifikasi',
          message: 'Belum ada notifikasi pada filter ini.',
        ),
      );
    }

    final errorBanner = viewModel.notificationsError;
    final hasErrorBanner = errorBanner != null;
    final hasFooter =
        viewModel.isLoadingMoreNotifications ||
        viewModel.loadMoreNotificationsError != null ||
        viewModel.hasMoreNotifications;
    final itemCount =
        (hasErrorBanner ? 1 : 0) +
        viewModel.notifications.length +
        (hasFooter ? 1 : 0);

    return RefreshIndicator(
      onRefresh: viewModel.loadNotifications,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (hasErrorBanner && index == 0) {
            return _InlineErrorBanner(
              message: errorBanner,
              onRetry: viewModel.loadNotifications,
            );
          }
          final itemIndex = index - (hasErrorBanner ? 1 : 0);
          if (itemIndex < viewModel.notifications.length) {
            return _NotificationCard(item: viewModel.notifications[itemIndex]);
          }
          return _PaginationFooter(
            buttonKey: const Key('notifications_load_more'),
            isLoading: viewModel.isLoadingMoreNotifications,
            error: viewModel.loadMoreNotificationsError,
            onLoadMore: viewModel.loadMoreNotifications,
          );
        },
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item});

  final AdminNotification item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = _NotificationVisualStyle.fromType(
      item.type,
      isRead: item.isRead,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: item.isRead
            ? AppColors.surface
            : style.softColor.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isRead
              ? AppColors.border
              : style.accentColor.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: item.isRead ? style.softColor : style.accentColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              style.icon,
              size: 20,
              color: item.isRead ? style.accentColor : Colors.white,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    if (style.label != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: style.softColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          style.label!,
                          style: TextStyle(
                            color: style.accentColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    if (!item.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: style.accentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                Text(
                  item.message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (item.createdAt != null)
                  Text(
                    Formatters.dateTime(item.createdAt!),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.textHint,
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

class _NotificationVisualStyle {
  const _NotificationVisualStyle({
    required this.icon,
    required this.accentColor,
    required this.softColor,
    this.label,
  });

  final IconData icon;
  final Color accentColor;
  final Color softColor;
  final String? label;

  factory _NotificationVisualStyle.fromType(
    String? rawType, {
    required bool isRead,
  }) {
    final normalized = rawType?.trim().toLowerCase();
    return switch (normalized) {
      'stock' || 'stok' || 'low_stock' => const _NotificationVisualStyle(
        icon: Icons.warning_amber_rounded,
        accentColor: Color(0xFFB45309),
        softColor: Color(0xFFFEF3C7),
        label: 'Stok',
      ),
      'order' || 'pesanan' || 'checkout' => const _NotificationVisualStyle(
        icon: Icons.shopping_bag_outlined,
        accentColor: AppColors.success,
        softColor: AppColors.successSoft,
        label: 'Pesanan',
      ),
      'promotion' || 'promo' => const _NotificationVisualStyle(
        icon: Icons.local_offer_outlined,
        accentColor: AppColors.secondary,
        softColor: Color(0xFFF3E8FF),
        label: 'Promo',
      ),
      'general' || 'umum' || 'info' => _NotificationVisualStyle(
        icon: isRead
            ? Icons.notifications_none_rounded
            : Icons.notifications_active_rounded,
        accentColor: AppColors.primary,
        softColor: AppColors.primarySoft,
        label: 'Umum',
      ),
      'product' ||
      'produk' ||
      'category' ||
      'kategori' => const _NotificationVisualStyle(
        icon: Icons.inventory_2_outlined,
        accentColor: AppColors.secondary,
        softColor: Color(0xFFF3E8FF),
        label: 'Katalog',
      ),
      _ => _NotificationVisualStyle(
        icon: isRead
            ? Icons.notifications_none_rounded
            : Icons.notifications_active_rounded,
        accentColor: isRead ? AppColors.textSecondary : AppColors.primary,
        softColor: isRead ? AppColors.surfaceMuted : AppColors.primarySoft,
        label: (rawType != null && rawType.trim().isNotEmpty)
            ? rawType.trim()
            : null,
      ),
    };
  }
}

class _HistoriesTab extends StatelessWidget {
  const _HistoriesTab();

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminActivityViewModel>();
    return Column(
      children: [
        if (viewModel.isLoadingHistories && viewModel.histories.isNotEmpty)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(child: _buildList(viewModel)),
      ],
    );
  }

  Widget _buildList(AdminActivityViewModel viewModel) {
    if (viewModel.isLoadingHistories && viewModel.histories.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.historiesError case final message?
        when viewModel.histories.isEmpty) {
      return _RefreshableEmptyState(
        onRefresh: viewModel.loadHistories,
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Gagal memuat riwayat',
          message: message,
          isError: true,
          action: FilledButton.icon(
            onPressed: viewModel.loadHistories,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
        ),
      );
    }

    if (viewModel.histories.isEmpty) {
      return _RefreshableEmptyState(
        onRefresh: viewModel.loadHistories,
        child: const EmptyState(
          icon: Icons.history_rounded,
          title: 'Belum ada riwayat',
          message: 'Catatan aktivitas toko akan muncul di sini.',
        ),
      );
    }

    final errorBanner = viewModel.historiesError;
    final hasErrorBanner = errorBanner != null;
    final hasFooter =
        viewModel.isLoadingMoreHistories ||
        viewModel.loadMoreHistoriesError != null ||
        viewModel.hasMoreHistories;
    final itemCount =
        (hasErrorBanner ? 1 : 0) +
        viewModel.histories.length +
        (hasFooter ? 1 : 0);

    return RefreshIndicator(
      onRefresh: viewModel.loadHistories,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (hasErrorBanner && index == 0) {
            return _InlineErrorBanner(
              message: errorBanner,
              onRetry: viewModel.loadHistories,
            );
          }
          final itemIndex = index - (hasErrorBanner ? 1 : 0);
          if (itemIndex < viewModel.histories.length) {
            return _HistoryCard(item: viewModel.histories[itemIndex]);
          }
          return _PaginationFooter(
            buttonKey: const Key('histories_load_more'),
            isLoading: viewModel.isLoadingMoreHistories,
            error: viewModel.loadMoreHistoriesError,
            onLoadMore: viewModel.loadMoreHistories,
          );
        },
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item});

  final ActivityHistory item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = _HistoryVisualStyle.fromActivity(item.activity);
    final meta = [
      if (item.actor != null) item.actor!,
      if (item.category != null) item.category!,
      if (item.createdAt != null) Formatters.dateTime(item.createdAt!),
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: style.softColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              style.icon,
              size: 20,
              color: style.accentColor,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  item.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (meta.isNotEmpty)
                  Text(
                    meta,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.textHint,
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

class _HistoryVisualStyle {
  const _HistoryVisualStyle({
    required this.icon,
    required this.accentColor,
    required this.softColor,
  });

  final IconData icon;
  final Color accentColor;
  final Color softColor;

  factory _HistoryVisualStyle.fromActivity(String? rawActivity) {
    final normalized = rawActivity?.trim().toLowerCase() ?? '';
    if (normalized.startsWith('cart')) {
      return const _HistoryVisualStyle(
        icon: Icons.shopping_cart_outlined,
        accentColor: AppColors.primary,
        softColor: AppColors.primarySoft,
      );
    }
    if (normalized.startsWith('checkout') || normalized.startsWith('order')) {
      return const _HistoryVisualStyle(
        icon: Icons.shopping_bag_outlined,
        accentColor: AppColors.success,
        softColor: AppColors.successSoft,
      );
    }
    if (normalized.startsWith('profile') || normalized.startsWith('avatar')) {
      return const _HistoryVisualStyle(
        icon: Icons.person_outline_rounded,
        accentColor: AppColors.secondary,
        softColor: Color(0xFFF3E8FF),
      );
    }
    if (normalized.startsWith('product') || normalized.startsWith('category')) {
      return const _HistoryVisualStyle(
        icon: Icons.inventory_2_outlined,
        accentColor: Color(0xFFB45309),
        softColor: Color(0xFFFEF3C7),
      );
    }
    return const _HistoryVisualStyle(
      icon: Icons.history_rounded,
      accentColor: AppColors.primary,
      softColor: AppColors.primarySoft,
    );
  }
}

class _RefreshableEmptyState extends StatelessWidget {
  const _RefreshableEmptyState({required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        MessageBanner(message: message),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba lagi'),
          ),
        ),
      ],
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.buttonKey,
    required this.isLoading,
    required this.error,
    required this.onLoadMore,
  });

  final Key buttonKey;
  final bool isLoading;
  final String? error;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null) {
      return Column(
        spacing: 10,
        children: [
          MessageBanner(message: error!),
          OutlinedButton(
            onPressed: onLoadMore,
            child: const Text('Muat lagi'),
          ),
        ],
      );
    }
    return Center(
      child: OutlinedButton(
        key: buttonKey,
        onPressed: onLoadMore,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Text('Muat Lebih Banyak'),
            Icon(Icons.expand_more_rounded, size: 20),
          ],
        ),
      ),
    );
  }
}

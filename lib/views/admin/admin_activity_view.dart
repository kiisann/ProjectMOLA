import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/activity_history.dart';
import '../../models/admin_notification.dart';
import '../../repositories/admin_repository.dart';
import '../../viewmodels/admin_activity_view_model.dart';
import '../widgets/empty_state.dart';
import '../widgets/message_banner.dart';

/// Halaman aktivitas admin: tab Notifikasi dan tab Riwayat.
class AdminActivityView extends StatelessWidget {
  const AdminActivityView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          AdminActivityViewModel(context.read<AdminRepository>())..init(),
      child: const _AdminActivityBody(),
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
              );
            },
          ),
        ),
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
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat notifikasi',
        message: message,
        isError: true,
        action: FilledButton.icon(
          onPressed: viewModel.loadNotifications,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba lagi'),
        ),
      );
    }

    if (viewModel.notifications.isEmpty) {
      return const EmptyState(
        icon: Icons.notifications_none_rounded,
        title: 'Tidak ada notifikasi',
        message: 'Belum ada notifikasi pada filter ini.',
      );
    }

    final hasFooter =
        viewModel.isLoadingMoreNotifications ||
        viewModel.loadMoreNotificationsError != null ||
        viewModel.hasMoreNotifications;

    return RefreshIndicator(
      onRefresh: viewModel.loadNotifications,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: viewModel.notifications.length + (hasFooter ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index < viewModel.notifications.length) {
            return _NotificationCard(item: viewModel.notifications[index]);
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: item.isRead
            ? AppColors.surface
            : AppColors.primarySoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isRead
              ? AppColors.border
              : AppColors.primary.withValues(alpha: 0.25),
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
              color: item.isRead ? AppColors.surfaceMuted : AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              item.isRead
                  ? Icons.notifications_none_rounded
                  : Icons.notifications_active_rounded,
              size: 20,
              color: item.isRead ? AppColors.textSecondary : Colors.white,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    if (!item.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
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
                    Formatters.date(item.createdAt!),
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

class _HistoriesTab extends StatelessWidget {
  const _HistoriesTab();

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminActivityViewModel>();

    if (viewModel.isLoadingHistories && viewModel.histories.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.historiesError case final message?
        when viewModel.histories.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat riwayat',
        message: message,
        isError: true,
        action: FilledButton.icon(
          onPressed: viewModel.loadHistories,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba lagi'),
        ),
      );
    }

    if (viewModel.histories.isEmpty) {
      return const EmptyState(
        icon: Icons.history_rounded,
        title: 'Belum ada riwayat',
        message: 'Catatan aktivitas toko akan muncul di sini.',
      );
    }

    final hasFooter =
        viewModel.isLoadingMoreHistories ||
        viewModel.loadMoreHistoriesError != null ||
        viewModel.hasMoreHistories;

    return RefreshIndicator(
      onRefresh: viewModel.loadHistories,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: viewModel.histories.length + (hasFooter ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index < viewModel.histories.length) {
            return _HistoryCard(item: viewModel.histories[index]);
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
    final meta = [
      if (item.actor != null) item.actor!,
      if (item.category != null) item.category!,
      if (item.createdAt != null) Formatters.date(item.createdAt!),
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
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.history_rounded,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(item.title, style: theme.textTheme.titleSmall),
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

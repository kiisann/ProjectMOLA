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
            'Silakan masuk ke akunmu untuk melihat notifikasi promo, '
            'informasi pesanan, dan riwayat aktivitas.',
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
    final isAdmin = context.select<AuthRepository, bool>(
      (auth) => auth.isAdmin,
    );
    final unreadCount = context.select<AdminRepository, int>(
      (repo) => repo.unreadNotificationsCount,
    );
    final isBusy = context.select<AdminActivityViewModel, bool>(
      (vm) => vm.isLoadingNotifications || vm.isLoadingHistories,
    );

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: Column(
          children: [
            _ActivityHeader(
              isAdmin: isAdmin,
              unreadCount: unreadCount,
              isBusy: isBusy,
              onRefresh: () => context.read<AdminActivityViewModel>().refresh(),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  const _NotificationsTab(),
                  _HistoriesTab(isAdmin: isAdmin),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityHeader extends StatelessWidget {
  const _ActivityHeader({
    required this.isAdmin,
    required this.unreadCount,
    required this.isBusy,
    required this.onRefresh,
  });

  final bool isAdmin;
  final int unreadCount;
  final bool isBusy;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: 10,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text('Aktivitas', style: theme.textTheme.titleLarge),
                      Text(
                        isAdmin
                            ? 'Pantau notifikasi dan catatan aktivitas toko.'
                            : 'Pantau promo, info pesanan, dan riwayat belanjamu.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (unreadCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 5,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(
                          '$unreadCount baru',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                Tooltip(
                  message: 'Muat ulang',
                  child: Material(
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: isBusy ? null : onRefresh,
                      child: SizedBox.square(
                        dimension: 38,
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 20,
                          color: isBusy
                              ? AppColors.textHint
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: TabBar(
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x120F172A),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(
                    height: 38,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        Icon(Icons.notifications_outlined, size: 17),
                        Text('Notifikasi'),
                      ],
                    ),
                  ),
                  Tab(
                    height: 38,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        Icon(Icons.history_rounded, size: 17),
                        Text('Riwayat'),
                      ],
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            height: 38,
            child: ListView.separated(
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
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
        ),
        if (viewModel.isLoadingNotifications &&
            viewModel.notifications.isNotEmpty)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(child: _buildList(context, viewModel)),
      ],
    );
  }

  Widget _buildList(BuildContext context, AdminActivityViewModel viewModel) {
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
            final item = viewModel.notifications[itemIndex];
            return _NotificationCard(
              item: item,
              onTap: () => _showNotificationDetail(context, item),
            );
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

  Future<void> _showNotificationDetail(
    BuildContext context,
    AdminNotification item,
  ) {
    final theme = Theme.of(context);
    final style = _NotificationVisualStyle.fromType(
      item.type,
      isRead: item.isRead,
    );

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Row(
              spacing: 12,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: item.isRead ? style.softColor : style.accentColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    style.icon,
                    size: 22,
                    color: item.isRead ? style.accentColor : Colors.white,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (style.label != null)
                            _TagBadge(
                              label: style.label!,
                              backgroundColor: style.softColor,
                              textColor: style.accentColor,
                            ),
                          _TagBadge(
                            label: item.isRead ? 'Dibaca' : 'Belum dibaca',
                            backgroundColor: item.isRead
                                ? AppColors.surfaceMuted
                                : style.softColor,
                            textColor: item.isRead
                                ? AppColors.textSecondary
                                : style.accentColor,
                          ),
                        ],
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
            Text(item.title, style: theme.textTheme.titleMedium),
            Text(
              item.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final AdminNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = _NotificationVisualStyle.fromType(
      item.type,
      isRead: item.isRead,
    );
    final cardColor = item.isRead
        ? AppColors.surface
        : Color.alphaBlend(
            style.softColor.withValues(alpha: 0.35),
            AppColors.surface,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: item.isRead
              ? AppColors.border
              : style.accentColor.withValues(alpha: 0.28),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                if (!item.isRead)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 4,
                    child: ColoredBox(color: style.accentColor),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    item.isRead ? 14 : 16,
                    14,
                    14,
                    14,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    spacing: 12,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: item.isRead
                              ? style.softColor
                              : style.accentColor,
                          borderRadius: BorderRadius.circular(14),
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
                          spacing: 6,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 8,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: item.isRead
                                          ? FontWeight.w600
                                          : FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (style.label != null)
                                  _TagBadge(
                                    label: style.label!,
                                    backgroundColor: style.softColor,
                                    textColor: style.accentColor,
                                  ),
                                if (!item.isRead)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: style.accentColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Text(
                              item.message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                if (item.createdAt != null)
                                  Expanded(
                                    child: Row(
                                      spacing: 4,
                                      children: [
                                        const Icon(
                                          Icons.schedule_rounded,
                                          size: 13,
                                          color: AppColors.textHint,
                                        ),
                                        Flexible(
                                          child: Text(
                                            Formatters.dateTime(
                                              item.createdAt!,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: AppColors.textHint,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  const Spacer(),
                                Text(
                                  item.isRead ? 'Dibaca' : 'Belum dibaca',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: item.isRead
                                        ? AppColors.textHint
                                        : style.accentColor,
                                    fontWeight: item.isRead
                                        ? FontWeight.w500
                                        : FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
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
  const _HistoriesTab({required this.isAdmin});

  final bool isAdmin;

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
        child: EmptyState(
          icon: Icons.history_rounded,
          title: 'Belum ada riwayat',
          message: isAdmin
              ? 'Catatan aktivitas toko akan muncul di sini.'
              : 'Catatan aktivitas akun dan belanjamu akan muncul di sini.',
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

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 12,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: style.softColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: style.accentColor.withValues(alpha: 0.18),
              ),
            ),
            child: Icon(style.icon, size: 20, color: style.accentColor),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    if (item.category != null)
                      _TagBadge(
                        label: item.category!,
                        backgroundColor: style.softColor,
                        textColor: style.accentColor,
                      ),
                  ],
                ),
                Text(
                  item.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                if (item.actor != null || item.createdAt != null) ...[
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      if (item.actor != null)
                        _MetaItem(
                          icon: Icons.person_outline_rounded,
                          text: item.actor!,
                        ),
                      if (item.createdAt != null)
                        _MetaItem(
                          icon: Icons.schedule_rounded,
                          text: Formatters.dateTime(item.createdAt!),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(icon, size: 13, color: AppColors.textHint),
        Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: AppColors.textHint),
        ),
      ],
    );
  }
}

class _TagBadge extends StatelessWidget {
  const _TagBadge({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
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

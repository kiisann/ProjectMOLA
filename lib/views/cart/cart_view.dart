import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/cart.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/cart_repository.dart';
import '../../viewmodels/cart_view_model.dart';
import '../auth/login_view.dart';
import '../widgets/empty_state.dart';
import '../widgets/message_banner.dart';
import '../widgets/product_image.dart';

/// Tab Keranjang: ajakan login untuk tamu, atau daftar item keranjang aktif
/// beserta pengaturan jumlah, hapus item, dan kosongkan keranjang.
class CartView extends StatelessWidget {
  const CartView({super.key, required this.onShop});

  final VoidCallback onShop;

  @override
  Widget build(BuildContext context) {
    final userId = context.select<AuthRepository, int?>(
      (auth) => auth.currentUser?.id,
    );
    if (userId == null) {
      return const _GuestCartView();
    }
    return ChangeNotifierProvider(
      key: ValueKey(userId),
      create: (context) =>
          CartViewModel(context.read<CartRepository>())..load(),
      child: _CartContent(onShop: onShop),
    );
  }
}

class _GuestCartView extends StatelessWidget {
  const _GuestCartView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Keranjang')),
      body: EmptyState(
        icon: Icons.shopping_cart_outlined,
        title: 'Masuk untuk lihat keranjang',
        message:
            'Silakan masuk ke akunmu untuk menambahkan dan melihat produk '
            'di keranjang belanja.',
        action: FilledButton.icon(
          onPressed: () => LoginView.open(
            context,
            subtitle: 'Masuk dulu untuk melihat keranjang belanjamu.',
          ),
          icon: const Icon(Icons.login_rounded),
          label: const Text('Masuk'),
        ),
      ),
    );
  }
}

class _CartContent extends StatelessWidget {
  const _CartContent({required this.onShop});

  final VoidCallback onShop;

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _removeItem(BuildContext context, CartItem item) async {
    final viewModel = context.read<CartViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus item?'),
        content: Text('Hapus "${item.product.name}" dari keranjang?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final success = await viewModel.removeItem(item.id);
    if (!context.mounted) return;
    _showMessage(
      context,
      success
          ? '${item.product.name} dihapus dari keranjang.'
          : viewModel.operationError ?? 'Gagal menghapus item.',
    );
  }

  Future<void> _confirmClearCart(BuildContext context) async {
    final viewModel = context.read<CartViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kosongkan keranjang?'),
        content: const Text(
          'Semua produk di dalam keranjang akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final success = await viewModel.clearCart();
    if (!context.mounted) return;
    _showMessage(
      context,
      success
          ? 'Keranjang berhasil dikosongkan.'
          : viewModel.operationError ?? 'Gagal mengosongkan keranjang.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CartViewModel>();
    final items = viewModel.items;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang'),
        actions: [
          if (items.isNotEmpty)
            TextButton.icon(
              key: const Key('cart_clear_button'),
              onPressed: () => _confirmClearCart(context),
              icon: const Icon(Icons.delete_sweep_outlined, size: 20),
              label: const Text('Kosongkan'),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            ),
        ],
      ),
      body: _buildBody(context, viewModel),
      bottomNavigationBar: items.isEmpty
          ? null
          : _CartSummaryBar(
              totalItems: viewModel.totalItems,
              totalPrice: viewModel.totalPrice,
            ),
    );
  }

  Widget _buildBody(BuildContext context, CartViewModel viewModel) {
    if (viewModel.isLoading && !viewModel.hasLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.errorMessage case final message? when !viewModel.hasLoaded) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat keranjang',
        message: message,
        isError: true,
        action: FilledButton.icon(
          onPressed: viewModel.refresh,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba lagi'),
        ),
      );
    }

    if (viewModel.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: viewModel.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.shopping_cart_outlined,
                title: 'Keranjang masih kosong',
                message:
                    'Belum ada produk di keranjang belanjamu. Yuk pilih '
                    'produk favoritmu dulu!',
                action: FilledButton.icon(
                  onPressed: onShop,
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('Mulai Belanja'),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (viewModel.actionError case final error?) ...[
            MessageBanner(message: error),
            const SizedBox(height: 12),
          ],
          for (var i = 0; i < viewModel.items.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _CartItemCard(
              item: viewModel.items[i],
              quantity: viewModel.displayQuantity(viewModel.items[i]),
              subtotal: viewModel.displaySubtotal(viewModel.items[i]),
              onIncrement: () => viewModel.increment(viewModel.items[i]),
              onDecrement: () => viewModel.decrement(viewModel.items[i]),
              onRemove: () => _removeItem(context, viewModel.items[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.quantity,
    required this.subtotal,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItem item;
  final int quantity;
  final double subtotal;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = item.product;

    return Container(
      key: Key('cart_item_${item.id}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 80,
              height: 80,
              color: AppColors.surfaceMuted,
              padding: const EdgeInsets.all(8),
              child: Opacity(
                opacity: product.isActive ? 1 : 0.5,
                child: ProductImage(imageUrl: product.imageUrl, iconSize: 32),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                          if (product.sku.isNotEmpty)
                            Text(
                              product.sku,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          if (!product.isActive)
                            Container(
                              margin: const EdgeInsets.only(top: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.dangerSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Produk tidak aktif',
                                style: TextStyle(
                                  color: AppColors.danger,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: Key('cart_remove_${item.id}'),
                      tooltip: 'Hapus item',
                      onPressed: onRemove,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
                Text(
                  Formatters.rupiah(item.price),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  spacing: 8,
                  children: [
                    _QuantityStepper(
                      itemId: item.id,
                      quantity: quantity,
                      onDecrement: quantity > 1 ? onDecrement : null,
                      onIncrement: product.isActive ? onIncrement : null,
                    ),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          Formatters.rupiah(subtotal),
                          key: Key('cart_subtotal_${item.id}'),
                          maxLines: 1,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppColors.price,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.itemId,
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int itemId;
  final int quantity;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('cart_dec_$itemId'),
            tooltip: 'Kurangi jumlah',
            onPressed: onDecrement,
            constraints: const BoxConstraints.tightFor(width: 34, height: 34),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.remove_rounded, size: 18),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 32),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Center(
                child: Text(
                  '$quantity',
                  key: Key('cart_qty_$itemId'),
                  maxLines: 1,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            key: Key('cart_inc_$itemId'),
            tooltip: 'Tambah jumlah',
            onPressed: onIncrement,
            constraints: const BoxConstraints.tightFor(width: 34, height: 34),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.add_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _CartSummaryBar extends StatelessWidget {
  const _CartSummaryBar({required this.totalItems, required this.totalPrice});

  final int totalItems;
  final double totalPrice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  'Total ($totalItems item)',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  Formatters.rupiah(totalPrice),
                  key: const Key('cart_total_price'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.price,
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

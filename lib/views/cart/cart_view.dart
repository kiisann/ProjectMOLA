import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
              productCount: viewModel.productCount,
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

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: RefreshIndicator(
        onRefresh: viewModel.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                stock: viewModel.stockFor(viewModel.items[i]),
                canIncrement: viewModel.canIncrement(viewModel.items[i]),
                canEditQuantity: viewModel.canEditQuantity(viewModel.items[i]),
                onIncrement: () => viewModel.increment(viewModel.items[i]),
                onDecrement: () => viewModel.decrement(viewModel.items[i]),
                onQuantityChanged: (qty) =>
                    viewModel.setQuantity(viewModel.items[i], qty),
                onRemove: () => _removeItem(context, viewModel.items[i]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.quantity,
    required this.subtotal,
    required this.stock,
    required this.canIncrement,
    required this.canEditQuantity,
    required this.onIncrement,
    required this.onDecrement,
    required this.onQuantityChanged,
    required this.onRemove,
  });

  final CartItem item;
  final int quantity;
  final double subtotal;
  final int? stock;
  final bool canIncrement;
  final bool canEditQuantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final ValueChanged<int> onQuantityChanged;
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
                          if (product.isMissing)
                            _StatusPill(
                              label: 'Produk tidak tersedia',
                              backgroundColor: AppColors.dangerSoft,
                              textColor: AppColors.danger,
                            )
                          else if (!product.isActive)
                            _StatusPill(
                              label: 'Produk tidak aktif',
                              backgroundColor: AppColors.dangerSoft,
                              textColor: AppColors.danger,
                            )
                          else if (stock != null && stock! <= 0)
                            _StatusPill(
                              label: 'Stok habis',
                              backgroundColor: AppColors.dangerSoft,
                              textColor: AppColors.danger,
                            )
                          else if (stock != null && quantity >= stock!)
                            _StatusPill(
                              label: 'Stok maksimal ($stock)',
                              backgroundColor: const Color(0xFFFEF3C7),
                              textColor: const Color(0xFFB45309),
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
                      maxQuantity: stock,
                      canEdit: canEditQuantity,
                      onDecrement: quantity > 1 && !product.isMissing
                          ? onDecrement
                          : null,
                      onIncrement: canIncrement ? onIncrement : null,
                      onQuantityChanged: onQuantityChanged,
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

class _QuantityStepper extends StatefulWidget {
  const _QuantityStepper({
    required this.itemId,
    required this.quantity,
    required this.maxQuantity,
    required this.canEdit,
    required this.onDecrement,
    required this.onIncrement,
    required this.onQuantityChanged,
  });

  final int itemId;
  final int quantity;
  final int? maxQuantity;
  final bool canEdit;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final ValueChanged<int> onQuantityChanged;

  @override
  State<_QuantityStepper> createState() => _QuantityStepperState();
}

class _QuantityStepperState extends State<_QuantityStepper> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.quantity}');
    _focusNode = FocusNode()..addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant _QuantityStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.quantity != oldWidget.quantity) {
      final currentParsed = int.tryParse(_controller.text.trim());
      if (currentParsed != widget.quantity) {
        _setControllerText('${widget.quantity}');
      }
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _setControllerText(String value) {
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  void _onFocusChanged() {
    if (mounted) {
      setState(() {});
    }
    if (!_focusNode.hasFocus) {
      _commitOrRestore();
    }
  }

  void _onTextChanged(String raw) {
    if (!widget.canEdit) return;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;

    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1) return;

    final max = widget.maxQuantity;
    final effective = (max != null && max > 0 && parsed > max) ? max : parsed;
    if (effective != parsed) {
      _setControllerText('$effective');
    }
    if (effective != widget.quantity) {
      widget.onQuantityChanged(effective);
    }
  }

  void _commitOrRestore() {
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed == null || parsed < 1) {
      _setControllerText('${widget.quantity}');
      return;
    }
    final max = widget.maxQuantity;
    final effective = (max != null && max > 0 && parsed > max) ? max : parsed;
    if (_controller.text != '$effective') {
      _setControllerText('$effective');
    }
    if (widget.canEdit && effective != widget.quantity) {
      widget.onQuantityChanged(effective);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFocused = _focusNode.hasFocus;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFocused ? AppColors.primary : AppColors.border,
          width: isFocused ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('cart_dec_${widget.itemId}'),
            tooltip: 'Kurangi jumlah',
            onPressed: widget.onDecrement == null
                ? null
                : () {
                    _focusNode.unfocus();
                    widget.onDecrement!();
                  },
            constraints: const BoxConstraints.tightFor(width: 34, height: 34),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.remove_rounded, size: 18),
          ),
          SizedBox(
            width: 44,
            child: TextField(
              key: Key('cart_qty_${widget.itemId}'),
              controller: _controller,
              focusNode: _focusNode,
              enabled: widget.canEdit,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              textAlign: TextAlign.center,
              maxLines: 1,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: widget.canEdit
                    ? AppColors.textPrimary
                    : AppColors.textHint,
              ),
              decoration: const InputDecoration(
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 2,
                  vertical: 6,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
              ),
              onChanged: _onTextChanged,
              onSubmitted: (_) => _commitOrRestore(),
            ),
          ),
          IconButton(
            key: Key('cart_inc_${widget.itemId}'),
            tooltip: 'Tambah jumlah',
            onPressed: widget.onIncrement == null
                ? null
                : () {
                    _focusNode.unfocus();
                    widget.onIncrement!();
                  },
            constraints: const BoxConstraints.tightFor(width: 34, height: 34),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.add_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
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
      margin: const EdgeInsets.only(top: 2),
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

class _CartSummaryBar extends StatelessWidget {
  const _CartSummaryBar({required this.productCount, required this.totalPrice});

  final int productCount;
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
                  'Total ($productCount produk)',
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

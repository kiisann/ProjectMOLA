import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/product.dart';
import '../../repositories/admin_repository.dart';
import '../../viewmodels/admin_products_view_model.dart';
import '../widgets/empty_state.dart';
import '../widgets/message_banner.dart';
import '../widgets/product_image.dart';
import 'admin_product_form_view.dart';

/// Halaman pengelolaan produk untuk admin: daftar, cari, tambah, edit, hapus.
class AdminProductsView extends StatelessWidget {
  const AdminProductsView({super.key, this.pickProductImage});

  final ProductImagePicker? pickProductImage;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          AdminProductsViewModel(context.read<AdminRepository>())..init(),
      child: _AdminProductsBody(pickProductImage: pickProductImage),
    );
  }
}

class _AdminProductsBody extends StatefulWidget {
  const _AdminProductsBody({this.pickProductImage});

  final ProductImagePicker? pickProductImage;

  @override
  State<_AdminProductsBody> createState() => _AdminProductsBodyState();
}

class _AdminProductsBodyState extends State<_AdminProductsBody> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openForm({Product? product}) async {
    final viewModel = context.read<AdminProductsViewModel>();
    if (viewModel.categories.isEmpty && product == null) {
      _showMessage('Tambahkan kategori terlebih dahulu sebelum menambah produk.');
      return;
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminProductFormView(
          product: product,
          categories: viewModel.categories,
          pickImage: widget.pickProductImage,
        ),
      ),
    );
    if (saved != true || !mounted) return;
    await viewModel.refresh();
    if (!mounted) return;
    _showMessage(
      product == null
          ? 'Produk berhasil ditambahkan.'
          : 'Produk berhasil diperbarui.',
    );
  }

  Future<void> _confirmDelete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('Produk "${product.name}" akan dihapus permanen.'),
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
    if (confirmed != true || !mounted) return;

    final viewModel = context.read<AdminProductsViewModel>();
    final success = await viewModel.deleteProduct(product.id);
    if (!mounted) return;
    _showMessage(
      success
          ? 'Produk berhasil dihapus.'
          : viewModel.errorMessage ?? 'Gagal menghapus produk.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminProductsViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Produk')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'admin_products_fab',
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Produk'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              key: const Key('admin_product_search'),
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: viewModel.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari nama atau SKU produk...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          viewModel.search('');
                        },
                      ),
              ),
            ),
          ),
          Expanded(child: _buildBody(viewModel)),
        ],
      ),
    );
  }

  Widget _buildBody(AdminProductsViewModel viewModel) {
    if (viewModel.isLoading && viewModel.products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.errorMessage case final message?
        when viewModel.products.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat produk',
        message: message,
        isError: true,
        action: FilledButton.icon(
          onPressed: viewModel.refresh,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba lagi'),
        ),
      );
    }

    if (viewModel.products.isEmpty) {
      return const EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Belum ada produk',
        message: 'Tekan tombol Tambah Produk untuk menambahkan produk baru.',
      );
    }

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          if (viewModel.isLoading)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (viewModel.errorMessage case final message?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MessageBanner(message: message),
            ),
          for (final product in viewModel.products) ...[
            _AdminProductTile(
              product: product,
              onEdit: () => _openForm(product: product),
              onDelete: () => _confirmDelete(product),
            ),
            const SizedBox(height: 12),
          ],
          if (viewModel.isLoadingMore)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (viewModel.loadMoreError case final error?)
            Column(
              spacing: 10,
              children: [
                MessageBanner(message: error),
                OutlinedButton(
                  onPressed: viewModel.loadMore,
                  child: const Text('Muat lagi'),
                ),
              ],
            )
          else if (viewModel.hasNextPage)
            Center(
              child: OutlinedButton(
                onPressed: viewModel.loadMore,
                child: const Text('Muat Lebih Banyak'),
              ),
            ),
        ],
      ),
    );
  }
}

class _AdminProductTile extends StatelessWidget {
  const _AdminProductTile({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Container(
            width: 72,
            height: 72,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: ProductImage(imageUrl: product.imageUrl, iconSize: 28),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Row(
                  spacing: 6,
                  children: [
                    if (product.category != null)
                      _StatusPill(
                        label: product.category!.name,
                        background: AppColors.primarySoft,
                        foreground: AppColors.primary,
                      ),
                    _StatusPill(
                      label: product.isActive ? 'Aktif' : 'Nonaktif',
                      background: product.isActive
                          ? AppColors.successSoft
                          : AppColors.surfaceMuted,
                      foreground: product.isActive
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                  ],
                ),
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  Formatters.rupiah(product.price),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.price,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'SKU ${product.sku.isEmpty ? '-' : product.sku} · Stok ${product.stock}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: product.stock <= 0
                        ? AppColors.danger
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                tooltip: 'Edit produk',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              IconButton(
                tooltip: 'Hapus produk',
                onPressed: onDelete,
                color: AppColors.danger,
                icon: const Icon(Icons.delete_outline, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

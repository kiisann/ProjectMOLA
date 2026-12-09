import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/product.dart';
import '../../repositories/catalog_repository.dart';
import '../../viewmodels/product_detail_view_model.dart';
import '../auth/login_view.dart';
import '../widgets/message_banner.dart';
import '../widgets/product_image.dart';

/// Membuka modal bottom sheet detail produk.
Future<void> showProductDetailSheet(BuildContext context, Product product) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => ChangeNotifierProvider(
      create: (ctx) => ProductDetailViewModel(
        ctx.read<CatalogRepository>(),
        initialProduct: product,
      )..loadDetail(product.id),
      child: const _ProductDetailSheet(),
    ),
  );
}

class _ProductDetailSheet extends StatelessWidget {
  const _ProductDetailSheet();

  Future<void> _addToCart(BuildContext context) async {
    final loggedIn = await LoginView.ensureLoggedIn(
      context,
      subtitle: 'Masuk dulu untuk menambahkan produk ke keranjang.',
    );
    if (!loggedIn || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Fitur keranjang belanja akan ditambahkan berikutnya.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProductDetailViewModel>();
    final product = viewModel.product;
    final theme = Theme.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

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
                    'Detail Produk',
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
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          if (product == null)
            const Padding(
              padding: EdgeInsets.all(48),
              child: CircularProgressIndicator(),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    Container(
                      height: 240,
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primarySoft,
                            AppColors.surfaceMuted,
                          ],
                        ),
                      ),
                      child: ProductImage(
                        imageUrl: product.imageUrl,
                        iconSize: 64,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        [
                          if (product.category != null) product.category!.name,
                          if (product.sku.isNotEmpty) 'SKU ${product.sku}',
                        ].join(' · '),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      product.name,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Formatters.rupiah(product.price),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.price,
                        fontSize: 24,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: _SpecColumn(
                            icon: Icons.inventory_2_outlined,
                            label: 'Stok Tersedia',
                            value: product.isAvailable
                                ? '${product.stock} unit'
                                : 'Stok habis',
                            valueColor: product.isAvailable
                                ? AppColors.textPrimary
                                : AppColors.danger,
                          ),
                        ),
                        Expanded(
                          child: _SpecColumn(
                            icon: Icons.scale_outlined,
                            label: 'Berat Produk',
                            value: product.weight > 0
                                ? Formatters.weight(product.weight)
                                : '-',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Deskripsi Lengkap',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (product.description?.trim().isNotEmpty ?? false)
                          ? product.description!
                          : 'Tidak ada deskripsi produk.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (product != null)
            Container(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0F0F172A),
                    blurRadius: 16,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: product.isAvailable
                      ? () => _addToCart(context)
                      : null,
                  icon: const Icon(Icons.shopping_cart_outlined, size: 20),
                  label: const Text('Tambah ke Keranjang'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SpecColumn extends StatelessWidget {
  const _SpecColumn({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        spacing: 10,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: AppColors.primary),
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
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: valueColor ?? AppColors.textPrimary,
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

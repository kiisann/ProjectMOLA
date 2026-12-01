import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../repositories/catalog_repository.dart';
import '../../viewmodels/catalog_view_model.dart';
import '../widgets/product_image.dart';
import 'product_detail_view.dart';

/// Tampilan katalog produk bergaya MolaMart: pencarian, filter kategori, dan grid.
class CatalogView extends StatelessWidget {
  const CatalogView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          CatalogViewModel(context.read<CatalogRepository>())..init(),
      child: const _CatalogBody(),
    );
  }
}

class _CatalogBody extends StatefulWidget {
  const _CatalogBody();

  @override
  State<_CatalogBody> createState() => _CatalogBodyState();
}

class _CatalogBodyState extends State<_CatalogBody> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  int _lastTriggeredLength = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      context.read<CatalogViewModel>().loadMore();
    }
  }

  void _submitSearch(String value) {
    final viewModel = context.read<CatalogViewModel>();
    viewModel.search(
      value,
      minPrice: viewModel.minPrice,
      maxPrice: viewModel.maxPrice,
    );
  }

  Future<void> _openPriceFilter() async {
    final viewModel = context.read<CatalogViewModel>();
    final result = await showDialog<(double?, double?)>(
      context: context,
      builder: (_) => _PriceFilterDialog(
        initialMin: viewModel.minPrice,
        initialMax: viewModel.maxPrice,
      ),
    );
    if (result == null || !mounted) return;
    await viewModel.search(
      _searchController.text,
      minPrice: result.$1,
      maxPrice: result.$2,
    );
  }

  void _clearAll() {
    _searchController.clear();
    context.read<CatalogViewModel>().clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CatalogViewModel>();
    if (viewModel.isLoading) {
      _lastTriggeredLength = 0;
    }
    final hasPriceFilter =
        viewModel.minPrice != null || viewModel.maxPrice != null;
    final theme = Theme.of(context);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('catalog_search'),
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _submitSearch,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Cari produk di MolaMart...',
                      hintStyle: const TextStyle(
                        color: AppColors.textHint,
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Hapus pencarian',
                              icon: const Icon(
                                Icons.close,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                                _submitSearch('');
                              },
                            ),
                      filled: true,
                      fillColor: AppColors.surfaceMuted,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                SizedBox.square(
                  dimension: 46,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _searchController.text.trim().isEmpty
                        ? null
                        : _openPriceFilter,
                    child: Tooltip(
                      message: 'Filter harga',
                      child: Badge(
                        isLabelVisible: hasPriceFilter,
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          Icons.tune,
                          color: _searchController.text.trim().isEmpty
                              ? AppColors.textHint
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (viewModel.categories.isNotEmpty) ...[
            _CategoryBar(
              categories: viewModel.categories,
              selectedCategoryId: viewModel.selectedCategoryId,
              onSelected: viewModel.selectCategory,
            ),
            const SizedBox(height: 10),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Katalog Produk',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${viewModel.products.length} produk ditampilkan',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildContent(viewModel)),
        ],
      ),
    );
  }

  Widget _buildContent(CatalogViewModel viewModel) {
    if (viewModel.isLoading && viewModel.products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.errorMessage case final message?
        when viewModel.products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              const Icon(
                Icons.cloud_off,
                size: 48,
                color: AppColors.textSecondary,
              ),
              Text(message, textAlign: TextAlign.center),
              FilledButton(
                onPressed: viewModel.refresh,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (viewModel.products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                size: 48,
                color: AppColors.textSecondary,
              ),
              const Text('Produk tidak ditemukan.', textAlign: TextAlign.center),
              if (viewModel.isFiltering)
                OutlinedButton(
                  onPressed: _clearAll,
                  child: const Text('Reset filter'),
                ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (viewModel.isLoading)
            const SliverToBoxAdapter(
              child: LinearProgressIndicator(minHeight: 2),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final product = viewModel.products[index];
                  final itemNumber = index + 1;
                  if (itemNumber % 7 == 0 &&
                      viewModel.hasNextPage &&
                      !viewModel.isLoadingMore &&
                      viewModel.loadMoreError == null &&
                      viewModel.products.length > _lastTriggeredLength) {
                    _lastTriggeredLength = viewModel.products.length;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        context.read<CatalogViewModel>().loadMore();
                      }
                    });
                  }
                  return _ProductCard(
                    product: product,
                    onTap: () => showProductDetailSheet(context, product),
                  );
                },
                childCount: viewModel.products.length,
              ),
            ),
          ),
          if (viewModel.isLoadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (viewModel.loadMoreError case final error?)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  spacing: 8,
                  children: [
                    Text(
                      error,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                    OutlinedButton(
                      onPressed: viewModel.loadMore,
                      child: const Text('Muat lagi'),
                    ),
                  ],
                ),
              ),
            )
          else if (viewModel.hasNextPage)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: Center(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.border),
                      backgroundColor: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: viewModel.loadMore,
                    child: const Text('Muat Lebih Banyak'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
  });

  final List<Category> categories;
  final int? selectedCategoryId;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final category = isAll ? null : categories[index - 1];
          final selected = isAll
              ? selectedCategoryId == null
              : selectedCategoryId == category!.id;
          return ChoiceChip(
            label: Text(isAll ? 'Semua' : category!.name),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => onSelected(isAll ? null : category!.id),
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.surface,
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.border,
            ),
            shape: const StadiumBorder(),
            labelStyle: TextStyle(
              color: selected ? Colors.white : AppColors.textPrimary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              fontSize: 13,
            ),
          );
        },
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoryName = product.category?.name ?? 'Umum';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                color: AppColors.background,
                padding: const EdgeInsets.all(10),
                child: ProductImage(imageUrl: product.imageUrl),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    '$categoryName · Stok ${product.stock}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.rupiah(product.price),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.price,
                      fontFamily: 'monospace',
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

class _PriceFilterDialog extends StatefulWidget {
  const _PriceFilterDialog({this.initialMin, this.initialMax});

  final double? initialMin;
  final double? initialMax;

  @override
  State<_PriceFilterDialog> createState() => _PriceFilterDialogState();
}

class _PriceFilterDialogState extends State<_PriceFilterDialog> {
  late final TextEditingController _minController;
  late final TextEditingController _maxController;

  @override
  void initState() {
    super.initState();
    _minController = TextEditingController(
      text: widget.initialMin?.round().toString() ?? '',
    );
    _maxController = TextEditingController(
      text: widget.initialMax?.round().toString() ?? '',
    );
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Filter Harga'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          TextField(
            controller: _minController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Harga minimum',
              prefixText: 'Rp ',
              border: OutlineInputBorder(),
            ),
          ),
          TextField(
            controller: _maxController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Harga maksimum',
              prefixText: 'Rp ',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop((null, null)),
          child: const Text('Reset'),
        ),
        FilledButton(
          onPressed: () {
            final min = double.tryParse(_minController.text.trim());
            final max = double.tryParse(_maxController.text.trim());
            Navigator.of(context).pop((min, max));
          },
          child: const Text('Terapkan'),
        ),
      ],
    );
  }
}

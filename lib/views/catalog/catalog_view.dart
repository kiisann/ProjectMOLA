import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/catalog_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../viewmodels/catalog_view_model.dart';
import '../widgets/brand_backdrop.dart';
import '../widgets/empty_state.dart';
import '../widgets/message_banner.dart';
import '../widgets/product_image.dart';
import '../widgets/user_avatar.dart';
import 'product_detail_view.dart';

typedef _PriceFilterResult = ({
  double? minPrice,
  double? maxPrice,
  PriceSortOrder sortOrder,
});

class CatalogView extends StatelessWidget {
  const CatalogView({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          CatalogViewModel(context.read<CatalogRepository>())..init(),
      child: _CatalogBody(onOpenProfile: onOpenProfile),
    );
  }
}

class _CatalogBody extends StatefulWidget {
  const _CatalogBody({this.onOpenProfile});

  final VoidCallback? onOpenProfile;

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
    final result = await showDialog<_PriceFilterResult>(
      context: context,
      builder: (_) => _PriceFilterDialog(
        initialMin: viewModel.minPrice,
        initialMax: viewModel.maxPrice,
        initialSort: viewModel.sortOrder,
      ),
    );
    if (result == null || !mounted) return;
    await viewModel.applyPriceFilter(
      minPrice: result.minPrice,
      maxPrice: result.maxPrice,
      sortOrder: result.sortOrder,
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
        viewModel.minPrice != null ||
        viewModel.maxPrice != null ||
        viewModel.sortOrder != PriceSortOrder.none;
    final theme = Theme.of(context);
    final isLoggedIn = context.select<AuthRepository, bool>(
      (auth) => auth.isLoggedIn,
    );
    final userName = context.select<AuthRepository, String?>(
      (auth) => auth.currentUser?.name,
    );
    final avatarUrl = context.select<ProfileRepository, String?>(
      (profile) => profile.current?.profile.avatarUrl,
    );
    final avatar = _HeaderAvatar(
      name: userName ?? '',
      isLoggedIn: isLoggedIn,
      imageUrl: isLoggedIn ? avatarUrl : null,
      onTap: widget.onOpenProfile,
    );
    final isCompact = MediaQuery.sizeOf(context).height < 640;

    return Column(
      children: [
        BrandBackdrop(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + (isCompact ? 12 : 16),
              20,
              isCompact ? 14 : 22,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isCompact) ...[
                  _Greeting(name: userName, avatar: avatar),
                  const SizedBox(height: 18),
                ],
                Row(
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
                          hintText: 'Cari produk di ${AppConfig.appName}...',
                          fillColor: AppColors.surface,
                          prefixIcon: const Icon(Icons.search_rounded),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                    _submitSearch('');
                                  },
                                ),
                        ),
                      ),
                    ),
                    Tooltip(
                      message: 'Filter harga',
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _openPriceFilter,
                          child: SizedBox.square(
                            dimension: 52,
                            child: Badge(
                              isLabelVisible: hasPriceFilter,
                              backgroundColor: AppColors.warning,
                              smallSize: 10,
                              alignment: const AlignmentDirectional(
                                0.45,
                                -0.45,
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.tune_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (isCompact) avatar,
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (viewModel.categories.isNotEmpty) ...[
          _CategoryBar(
            categories: viewModel.categories,
            selectedCategoryId: viewModel.selectedCategoryId,
            onSelected: viewModel.selectCategory,
          ),
          const SizedBox(height: 14),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Katalog Produk',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${viewModel.products.length} produk',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _buildContent(viewModel)),
      ],
    );
  }

  Widget _buildContent(CatalogViewModel viewModel) {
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
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Produk tidak ditemukan.',
        message: 'Coba kata kunci lain atau ubah filternya.',
        action: viewModel.isFiltering
            ? OutlinedButton(
                onPressed: _clearAll,
                child: const Text('Reset filter'),
              )
            : null,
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
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.64,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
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
              }, childCount: viewModel.products.length),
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
                  spacing: 10,
                  children: [
                    MessageBanner(message: error),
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
                    onPressed: viewModel.loadMore,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        Text('Muat Lebih Banyak'),
                        Icon(Icons.expand_more_rounded, size: 20),
                      ],
                    ),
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
      height: 40,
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
            avatar: isAll
                ? Icon(
                    Icons.apps_rounded,
                    size: 16,
                    color: selected ? Colors.white : AppColors.primary,
                  )
                : null,
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => onSelected(isAll ? null : category!.id),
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

    return DecoratedBox(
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
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(
                          color: AppColors.surfaceMuted,
                          padding: const EdgeInsets.all(12),
                          child: ProductImage(imageUrl: product.imageUrl),
                        ),
                        if (!product.isAvailable)
                          Container(
                            color: Colors.white.withValues(alpha: 0.6),
                            alignment: Alignment.center,
                            child: const _Tag(
                              label: 'Stok habis',
                              color: AppColors.textPrimary,
                              textColor: Colors.white,
                            ),
                          ),
                        Positioned(
                          top: 8,
                          left: 8,
                          right: 8,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _Tag(
                              label: categoryName,
                              color: Colors.white.withValues(alpha: 0.92),
                              textColor: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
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
                      Text(
                        Formatters.rupiah(product.price),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.price,
                        ),
                      ),
                      Row(
                        spacing: 4,
                        children: [
                          Icon(
                            product.isAvailable
                                ? Icons.inventory_2_outlined
                                : Icons.remove_shopping_cart_outlined,
                            size: 14,
                            color: product.isAvailable
                                ? AppColors.textHint
                                : AppColors.danger,
                          ),
                          Expanded(
                            child: Text(
                              product.isAvailable
                                  ? 'Stok ${product.stock}'
                                  : 'Habis',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: product.isAvailable
                                    ? AppColors.textSecondary
                                    : AppColors.danger,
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
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: textColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.name, required this.avatar});

  final String? name;
  final Widget avatar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firstName = name?.trim().split(' ').first ?? '';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                firstName.isEmpty ? 'Halo!' : 'Halo, $firstName',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Mau belanja apa hari ini?',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        avatar,
      ],
    );
  }
}

class _HeaderAvatar extends StatelessWidget {
  const _HeaderAvatar({
    required this.name,
    required this.isLoggedIn,
    this.imageUrl,
    this.onTap,
  });

  final String name;
  final bool isLoggedIn;
  final String? imageUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Buka profil',
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(2.5),
            child: isLoggedIn
                ? UserAvatar(name: name, imageUrl: imageUrl, radius: 21)
                : const SizedBox.square(
                    dimension: 42,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_outline_rounded,
                        size: 22,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _PriceFilterDialog extends StatefulWidget {
  const _PriceFilterDialog({
    this.initialMin,
    this.initialMax,
    this.initialSort = PriceSortOrder.none,
  });

  final double? initialMin;
  final double? initialMax;
  final PriceSortOrder initialSort;

  @override
  State<_PriceFilterDialog> createState() => _PriceFilterDialogState();
}

class _PriceFilterDialogState extends State<_PriceFilterDialog> {
  late final TextEditingController _minController;
  late final TextEditingController _maxController;
  late PriceSortOrder _selectedSort;
  String? _minError;
  String? _maxError;

  @override
  void initState() {
    super.initState();
    _minController = TextEditingController(
      text: widget.initialMin?.round().toString() ?? '',
    );
    _maxController = TextEditingController(
      text: widget.initialMax?.round().toString() ?? '',
    );
    _selectedSort = widget.initialSort;
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  void _apply() {
    final minText = _minController.text.trim();
    final maxText = _maxController.text.trim();
    final min = minText.isEmpty ? null : double.tryParse(minText);
    final max = maxText.isEmpty ? null : double.tryParse(maxText);

    String? minError;
    String? maxError;
    if (minText.isNotEmpty && (min == null || min < 0)) {
      minError = 'Harga minimum tidak valid.';
    }
    if (maxText.isNotEmpty && (max == null || max < 0)) {
      maxError = 'Harga maksimum tidak valid.';
    }
    if (minError == null &&
        maxError == null &&
        min != null &&
        max != null &&
        min > max) {
      maxError = 'Harga maksimum tidak boleh kurang dari minimum.';
    }

    if (minError != null || maxError != null) {
      setState(() {
        _minError = minError;
        _maxError = maxError;
      });
      return;
    }

    Navigator.of(context).pop((
      minPrice: min,
      maxPrice: max,
      sortOrder: _selectedSort,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sortOptions = <(Key, String, PriceSortOrder)>[
      (const Key('price_sort_none'), 'Default', PriceSortOrder.none),
      (const Key('price_sort_asc'), 'Termurah', PriceSortOrder.lowestFirst),
      (const Key('price_sort_desc'), 'Termahal', PriceSortOrder.highestFirst),
    ];

    return AlertDialog(
      title: const Text('Filter & Urutkan Harga'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'Urutkan Harga',
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (chipKey, label, order) in sortOptions)
                  ChoiceChip(
                    key: chipKey,
                    label: Text(label),
                    selected: _selectedSort == order,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _selectedSort = order),
                    side: BorderSide(
                      color: _selectedSort == order
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      color: _selectedSort == order
                          ? Colors.white
                          : AppColors.textPrimary,
                      fontWeight: _selectedSort == order
                          ? FontWeight.w700
                          : FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
            TextField(
              key: const Key('price_filter_min'),
              controller: _minController,
              keyboardType: TextInputType.number,
              onChanged: (_) {
                if (_minError != null || _maxError != null) {
                  setState(() {
                    _minError = null;
                    _maxError = null;
                  });
                }
              },
              decoration: InputDecoration(
                labelText: 'Harga minimum',
                prefixText: 'Rp ',
                errorText: _minError,
                errorMaxLines: 2,
              ),
            ),
            TextField(
              key: const Key('price_filter_max'),
              controller: _maxController,
              keyboardType: TextInputType.number,
              onChanged: (_) {
                if (_minError != null || _maxError != null) {
                  setState(() {
                    _minError = null;
                    _maxError = null;
                  });
                }
              },
              decoration: InputDecoration(
                labelText: 'Harga maksimum',
                prefixText: 'Rp ',
                errorText: _maxError,
                errorMaxLines: 2,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop((
            minPrice: null,
            maxPrice: null,
            sortOrder: PriceSortOrder.none,
          )),
          child: const Text('Reset'),
        ),
        FilledButton(onPressed: _apply, child: const Text('Terapkan')),
      ],
    );
  }
}

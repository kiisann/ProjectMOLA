import '../core/network/api_exception.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../repositories/catalog_repository.dart';
import 'base_view_model.dart';

/// Urutan harga produk di katalog.
enum PriceSortOrder { none, lowestFirst, highestFirst }

class CatalogViewModel extends BaseViewModel {
  CatalogViewModel(this._repository);

  static const int _maxClientFilterPages = 10;

  final CatalogRepository _repository;

  List<Category> _categories = const [];
  List<Product> _products = const [];
  int? _selectedCategoryId;
  String _keyword = '';
  double? _minPrice;
  double? _maxPrice;
  PriceSortOrder _sortOrder = PriceSortOrder.none;
  int _currentPage = 1;
  bool _hasNextPage = false;
  bool _isLoadingMore = false;
  String? _loadMoreError;

  List<Category> get categories => _categories;
  List<Product> get products => _products;
  int? get selectedCategoryId => _selectedCategoryId;
  String get keyword => _keyword;
  double? get minPrice => _minPrice;
  double? get maxPrice => _maxPrice;
  PriceSortOrder get sortOrder => _sortOrder;
  bool get hasNextPage => _hasNextPage;
  bool get isLoadingMore => _isLoadingMore;
  String? get loadMoreError => _loadMoreError;
  bool get isFiltering =>
      _selectedCategoryId != null ||
      _keyword.isNotEmpty ||
      _minPrice != null ||
      _maxPrice != null ||
      _sortOrder != PriceSortOrder.none;

  bool get _needsClientTransform =>
      _keyword.isNotEmpty ||
      _sortOrder != PriceSortOrder.none ||
      _minPrice != null ||
      _maxPrice != null;

  Future<void> init() async {
    await runTask(() async {
      final results = await Future.wait([
        _repository.fetchCategories(),
        _loadProductsFromFirstPage(),
      ]);
      final categoryResult = results[0] as PagedResult<Category>;
      _categories = categoryResult.items.where((c) => c.isActive).toList();
    });
  }

  Future<void> refresh() => runTask(() async {
    if (_categories.isEmpty) {
      final categoryResult = await _repository.fetchCategories();
      _categories = categoryResult.items.where((c) => c.isActive).toList();
    }
    await _loadProductsFromFirstPage();
  });

  Future<void> selectCategory(int? categoryId) {
    if (_selectedCategoryId == categoryId) return Future.value();
    _selectedCategoryId = categoryId;
    return _reloadFirstPage();
  }

  Future<void> search(
    String keyword, {
    double? minPrice,
    double? maxPrice,
    PriceSortOrder? sortOrder,
  }) {
    _keyword = keyword.trim();
    if (_keyword.isEmpty) {
      _minPrice = null;
      _maxPrice = null;
      _sortOrder = PriceSortOrder.none;
    } else {
      _minPrice = minPrice;
      _maxPrice = maxPrice;
      if (sortOrder != null) _sortOrder = sortOrder;
    }
    return _reloadFirstPage();
  }

  Future<void> applyPriceFilter({
    double? minPrice,
    double? maxPrice,
    PriceSortOrder sortOrder = PriceSortOrder.none,
  }) {
    _minPrice = minPrice;
    _maxPrice = maxPrice;
    _sortOrder = sortOrder;
    return _reloadFirstPage();
  }

  Future<void> clearFilters() {
    _selectedCategoryId = null;
    _keyword = '';
    _minPrice = null;
    _maxPrice = null;
    _sortOrder = PriceSortOrder.none;
    return _reloadFirstPage();
  }

  Future<void> loadMore() async {
    if (!_hasNextPage || isLoading || _isLoadingMore) return;
    _isLoadingMore = true;
    _loadMoreError = null;
    notifyListeners();

    try {
      final result = await _fetchPage(_currentPage + 1);
      final incoming = _needsClientTransform
          ? _filterProducts(result.items)
          : result.items;
      _products = [..._products, ...incoming];
      _currentPage = result.currentPage;
      _hasNextPage = result.hasNextPage;
    } on ApiException catch (error) {
      _loadMoreError = error.message;
    } catch (_) {
      _loadMoreError = 'Gagal memuat produk berikutnya.';
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> _reloadFirstPage() => runTask(_loadProductsFromFirstPage);

  Future<void> _loadProductsFromFirstPage() async {
    if (!_needsClientTransform) {
      final result = await _fetchPage(1);
      _applyFirstPage(result);
      return;
    }

    final first = await _fetchPage(1);
    final allItems = <Product>[...first.items];
    final lastPage = first.pagination?.lastPage ?? 1;
    final targetLastPage = lastPage > _maxClientFilterPages
        ? _maxClientFilterPages
        : lastPage;

    if (targetLastPage > 1) {
      final rest = await Future.wait([
        for (var p = 2; p <= targetLastPage; p++) _fetchPage(p),
      ]);
      for (final pageResult in rest) {
        allItems.addAll(pageResult.items);
      }
    }

    final filtered = _filterProducts(allItems);

    switch (_sortOrder) {
      case PriceSortOrder.lowestFirst:
        filtered.sort((a, b) => a.price.compareTo(b.price));
      case PriceSortOrder.highestFirst:
        filtered.sort((a, b) => b.price.compareTo(a.price));
      case PriceSortOrder.none:
        break;
    }

    _products = filtered;
    _currentPage = targetLastPage;
    _hasNextPage = lastPage > targetLastPage;
    _loadMoreError = null;
  }

  List<Product> _filterProducts(Iterable<Product> items) {
    final normalizedKeyword = _keyword.toLowerCase();
    return items.where((product) {
      if (normalizedKeyword.isNotEmpty &&
          !product.name.toLowerCase().contains(normalizedKeyword)) {
        return false;
      }
      if (_minPrice != null && product.price < _minPrice!) return false;
      if (_maxPrice != null && product.price > _maxPrice!) return false;
      return true;
    }).toList();
  }

  Future<PagedResult<Product>> _fetchPage(int page) {
    if (_keyword.isNotEmpty) {
      return _repository.searchProducts(
        keyword: _keyword,
        categoryId: _selectedCategoryId,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        page: page,
      );
    }
    if (_selectedCategoryId case final categoryId?) {
      return _repository.fetchProductsByCategory(categoryId, page: page);
    }
    return _repository.fetchProducts(page: page);
  }

  void _applyFirstPage(PagedResult<Product> result) {
    _products = result.items;
    _currentPage = result.currentPage;
    _hasNextPage = result.hasNextPage;
    _loadMoreError = null;
  }
}

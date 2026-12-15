import '../core/network/api_exception.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../repositories/catalog_repository.dart';
import 'base_view_model.dart';

/// Mengelola daftar kategori, produk, pencarian, filter, dan pagination katalog.
class CatalogViewModel extends BaseViewModel {
  CatalogViewModel(this._repository);

  final CatalogRepository _repository;

  List<Category> _categories = const [];
  List<Product> _products = const [];
  int? _selectedCategoryId;
  String _keyword = '';
  double? _minPrice;
  double? _maxPrice;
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
  bool get hasNextPage => _hasNextPage;
  bool get isLoadingMore => _isLoadingMore;
  String? get loadMoreError => _loadMoreError;
  bool get isFiltering =>
      _selectedCategoryId != null ||
      _keyword.isNotEmpty ||
      _minPrice != null ||
      _maxPrice != null;

  Future<void> init() async {
    await runTask(() async {
      final results = await Future.wait([
        _repository.fetchCategories(),
        _fetchPage(1),
      ]);
      final categoryResult = results[0] as PagedResult<Category>;
      final productResult = results[1] as PagedResult<Product>;

      _categories = categoryResult.items.where((c) => c.isActive).toList();
      _applyFirstPage(productResult);
    });
  }

  Future<void> refresh() => runTask(() async {
    if (_categories.isEmpty) {
      final categoryResult = await _repository.fetchCategories();
      _categories = categoryResult.items.where((c) => c.isActive).toList();
    }
    final productResult = await _fetchPage(1);
    _applyFirstPage(productResult);
  });

  Future<void> selectCategory(int? categoryId) {
    if (_selectedCategoryId == categoryId) return Future.value();
    _selectedCategoryId = categoryId;
    return _reloadFirstPage();
  }

  Future<void> search(String keyword, {double? minPrice, double? maxPrice}) {
    _keyword = keyword.trim();
    if (_keyword.isEmpty) {
      _minPrice = null;
      _maxPrice = null;
    } else {
      _minPrice = minPrice;
      _maxPrice = maxPrice;
    }
    return _reloadFirstPage();
  }

  Future<void> clearFilters() {
    _selectedCategoryId = null;
    _keyword = '';
    _minPrice = null;
    _maxPrice = null;
    return _reloadFirstPage();
  }

  Future<void> loadMore() async {
    if (!_hasNextPage || isLoading || _isLoadingMore) return;
    _isLoadingMore = true;
    _loadMoreError = null;
    notifyListeners();

    try {
      final result = await _fetchPage(_currentPage + 1);
      _products = [..._products, ...result.items];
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

  Future<void> _reloadFirstPage() => runTask(() async {
    final result = await _fetchPage(1);
    _applyFirstPage(result);
  });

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

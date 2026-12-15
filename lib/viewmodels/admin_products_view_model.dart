import 'dart:typed_data';

import '../core/network/api_exception.dart';
import '../core/utils/image_format.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../repositories/admin_repository.dart';
import '../repositories/catalog_repository.dart';
import 'base_view_model.dart';

/// Mengelola daftar produk admin: pencarian, pagination, dan hapus produk.
class AdminProductsViewModel extends BaseViewModel {
  AdminProductsViewModel(this._repository)
    : _seenCategoriesVersion = _repository.categoriesVersion {
    _repository.addListener(_onAdminDataChanged);
  }

  final AdminRepository _repository;

  int _seenCategoriesVersion;
  List<Product> _products = const [];
  List<Category> _categories = const [];
  String _keyword = '';
  int _currentPage = 1;
  bool _hasNextPage = false;
  bool _isLoadingMore = false;
  String? _loadMoreError;

  List<Product> get products => _products;
  List<Category> get categories => _categories;
  String get keyword => _keyword;
  bool get hasNextPage => _hasNextPage;
  bool get isLoadingMore => _isLoadingMore;
  String? get loadMoreError => _loadMoreError;

  Future<void> init() => runTask(() async {
    _seenCategoriesVersion = _repository.categoriesVersion;
    final results = await Future.wait([
      _repository.fetchAllCategories(),
      _fetchPage(1),
    ]);
    final categoryResult = results[0] as PagedResult<Category>;
    final productResult = results[1] as PagedResult<Product>;
    _categories = categoryResult.items;
    _applyFirstPage(productResult);
  });

  Future<void> refresh() => runTask(() async {
    _seenCategoriesVersion = _repository.categoriesVersion;
    final results = await Future.wait([
      _repository.fetchAllCategories(),
      _fetchPage(1),
    ]);
    final categoryResult = results[0] as PagedResult<Category>;
    final productResult = results[1] as PagedResult<Product>;
    _categories = categoryResult.items;
    _applyFirstPage(productResult);
  });

  void _onAdminDataChanged() {
    if (_repository.categoriesVersion == _seenCategoriesVersion) return;
    _seenCategoriesVersion = _repository.categoriesVersion;
    _reloadCategories();
  }

  Future<void> _reloadCategories() async {
    try {
      final result = await _repository.fetchAllCategories();
      _categories = result.items;
      notifyListeners();
    } catch (_) {
      // Tetap pertahankan daftar kategori terakhir bila gagal menyegarkan.
    }
  }

  Future<void> search(String keyword) {
    _keyword = keyword.trim();
    return runTask(() async {
      final result = await _fetchPage(1);
      _applyFirstPage(result);
    });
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

  Future<bool> deleteProduct(int id) => runTask(() async {
    await _repository.deleteProduct(id);
    _products = _products.where((product) => product.id != id).toList();
  });

  Future<PagedResult<Product>> _fetchPage(int page) {
    if (_keyword.isNotEmpty) {
      return _repository.searchProducts(keyword: _keyword, page: page);
    }
    return _repository.fetchProducts(page: page);
  }

  void _applyFirstPage(PagedResult<Product> result) {
    _products = result.items;
    _currentPage = result.currentPage;
    _hasNextPage = result.hasNextPage;
    _loadMoreError = null;
  }

  @override
  void dispose() {
    _repository.removeListener(_onAdminDataChanged);
    super.dispose();
  }
}

/// Mengelola form tambah dan edit produk agar error validasi tetap terisolasi.
class AdminProductFormViewModel extends BaseViewModel {
  AdminProductFormViewModel(this._repository);

  static const int maxImageBytes = 2 * 1024 * 1024;

  final AdminRepository _repository;

  /// Memeriksa format dan ukuran foto produk sebelum pratinjau atau dikirim.
  String? validateImage(Uint8List bytes) {
    if (ImageFormat.detect(bytes) == null) {
      return 'Format foto harus JPG, PNG, atau WEBP.';
    }
    if (bytes.length > maxImageBytes) {
      return 'Ukuran foto maksimal 2 MB.';
    }
    return null;
  }

  Future<bool> save({
    int? productId,
    required int categoryId,
    required String name,
    required String slug,
    required String sku,
    required double price,
    required int stock,
    required double weight,
    String? description,
    required bool isActive,
    Uint8List? imageBytes,
  }) => runTask(() async {
    ImageFormat? imageFormat;
    if (imageBytes != null) {
      final imageError = validateImage(imageBytes);
      if (imageError != null) throw ApiException(imageError);
      imageFormat = ImageFormat.detect(imageBytes);
    }

    final trimmedName = name.trim();
    final effectiveSlug = slug.trim().isEmpty
        ? AdminRepository.slugify(trimmedName)
        : slug.trim();
    final trimmedSku = sku.trim();
    final trimmedDesc = description?.trim();
    final normalizedDesc = (trimmedDesc == null || trimmedDesc.isEmpty)
        ? null
        : trimmedDesc;

    if (productId == null) {
      await _repository.createProduct(
        categoryId: categoryId,
        name: trimmedName,
        slug: effectiveSlug,
        sku: trimmedSku,
        price: price,
        stock: stock,
        weight: weight,
        description: normalizedDesc,
        isActive: isActive,
        imageBytes: imageBytes,
        imageFormat: imageFormat,
      );
    } else {
      await _repository.updateProduct(
        productId,
        categoryId: categoryId,
        name: trimmedName,
        slug: effectiveSlug,
        sku: trimmedSku,
        price: price,
        stock: stock,
        weight: weight,
        description: normalizedDesc,
        isActive: isActive,
        imageBytes: imageBytes,
        imageFormat: imageFormat,
      );
    }
  });
}

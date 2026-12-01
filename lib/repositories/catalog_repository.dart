import '../core/network/api_exception.dart';
import '../core/network/api_response.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../services/catalog_service.dart';

/// Hasil daftar item berhalaman beserta informasi pagination dari server.
class PagedResult<T> {
  const PagedResult({required this.items, this.pagination});

  final List<T> items;
  final Pagination? pagination;

  bool get hasNextPage => pagination?.hasNextPage ?? false;
  int get currentPage => pagination?.currentPage ?? 1;
}

/// Mengubah respons `CatalogService` menjadi model `Category` dan `Product`.
class CatalogRepository {
  CatalogRepository(this._service);

  final CatalogService _service;

  Future<PagedResult<Category>> fetchCategories({int page = 1}) async {
    final response = await _service.fetchCategories(page: page);
    return PagedResult(
      items: _parseList(response.data, Category.fromJson),
      pagination: response.pagination,
    );
  }

  Future<Category> fetchCategoryDetail(int id) async {
    final response = await _service.fetchCategoryDetail(id);
    if (response.data case final Map<String, dynamic> json) {
      return Category.fromJson(json);
    }
    throw const ApiException('Respons server tidak dikenali.');
  }

  Future<PagedResult<Product>> fetchProducts({int page = 1}) async {
    final response = await _service.fetchProducts(page: page);
    return PagedResult(
      items: _parseList(response.data, Product.fromJson),
      pagination: response.pagination,
    );
  }

  Future<PagedResult<Product>> fetchProductsByCategory(
    int categoryId, {
    int page = 1,
  }) async {
    final response = await _service.fetchProductsByCategory(
      categoryId,
      page: page,
    );
    return PagedResult(
      items: _parseList(response.data, Product.fromJson),
      pagination: response.pagination,
    );
  }

  Future<PagedResult<Product>> searchProducts({
    required String keyword,
    int? categoryId,
    double? minPrice,
    double? maxPrice,
    int page = 1,
  }) async {
    final response = await _service.searchProducts(
      keyword: keyword,
      categoryId: categoryId,
      minPrice: minPrice,
      maxPrice: maxPrice,
      page: page,
    );
    return PagedResult(
      items: _parseList(response.data, Product.fromJson),
      pagination: response.pagination,
    );
  }

  Future<Product> fetchProductDetail(int id) async {
    final response = await _service.fetchProductDetail(id);
    if (response.data case final Map<String, dynamic> json) {
      return Product.fromJson(json);
    }
    throw const ApiException('Respons server tidak dikenali.');
  }

  List<T> _parseList<T>(
    Object? raw,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    if (raw is! List) {
      throw const ApiException('Respons server tidak dikenali.');
    }
    return [
      for (final item in raw)
        if (item is Map<String, dynamic>) fromJson(item),
    ];
  }
}

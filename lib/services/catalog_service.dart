import '../core/network/api_client.dart';
import '../core/network/api_response.dart';

/// Pemanggilan endpoint katalog (kategori & produk). Hanya mengirim request;
/// pengolahan data dilakukan di `CatalogRepository`.
class CatalogService {
  CatalogService(this._api);

  final ApiClient _api;

  Future<ApiResponse> fetchCategories({int page = 1}) =>
      _api.get('/categories', query: {'page': page});

  Future<ApiResponse> fetchCategoryDetail(int id) =>
      _api.get('/categories/$id');

  Future<ApiResponse> fetchProducts({int page = 1}) =>
      _api.get('/products', query: {'page': page});

  Future<ApiResponse> fetchProductsByCategory(int categoryId, {int page = 1}) =>
      _api.get('/products/category/$categoryId', query: {'page': page});

  Future<ApiResponse> searchProducts({
    required String keyword,
    int? categoryId,
    double? minPrice,
    double? maxPrice,
    int page = 1,
  }) => _api.get(
    '/products/search',
    query: {
      'keyword': keyword,
      'category_id': ?categoryId,
      'min_price': ?minPrice,
      'max_price': ?maxPrice,
      'page': page,
    },
  );

  Future<ApiResponse> fetchProductDetail(int id) => _api.get('/products/$id');
}

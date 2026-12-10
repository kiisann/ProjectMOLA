import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_response.dart';

/// Pemanggilan endpoint admin: CRUD kategori & produk, notifikasi, dan
/// riwayat aktivitas.
class AdminService {
  AdminService(this._api);

  final ApiClient _api;

  Future<ApiResponse> createCategory(Map<String, dynamic> data) =>
      _api.post('/categories', data: data);

  Future<ApiResponse> updateCategory(int id, Map<String, dynamic> data) =>
      _api.put('/categories/$id', data: data);

  Future<ApiResponse> deleteCategory(int id) => _api.delete('/categories/$id');

  Future<ApiResponse> createProduct(Object data) =>
      _api.post('/products', data: data);

  Future<ApiResponse> updateProduct(int id, Map<String, dynamic> data) =>
      _api.put('/products/$id', data: data);

  /// Laravel/PHP hanya mem-parse file multipart pada request POST, sehingga
  /// update yang membawa foto dikirim sebagai POST dengan `_method: PUT`.
  Future<ApiResponse> updateProductWithFormData(int id, FormData data) =>
      _api.post('/products/$id', data: data);

  Future<ApiResponse> deleteProduct(int id) => _api.delete('/products/$id');

  Future<ApiResponse> fetchNotifications({bool? isRead, int page = 1}) =>
      _api.get(
        '/notifications',
        query: {
          'page': page,
          if (isRead != null) 'is_read': isRead ? 1 : 0,
        },
      );

  Future<ApiResponse> fetchHistories({int page = 1}) =>
      _api.get('/histories', query: {'page': page});
}

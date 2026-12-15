import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' hide Category;

import '../core/network/api_exception.dart';
import '../core/utils/image_format.dart';
import '../models/activity_history.dart';
import '../models/admin_notification.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../services/admin_service.dart';
import 'auth_repository.dart';
import 'catalog_repository.dart';

/// Mengelola data untuk fitur admin (CRUD kategori/produk) serta notifikasi
/// dan riwayat aktivitas per-pengguna. Memberi tahu pendengar saat data
/// kategori/produk berubah agar tab lain ikut menyegarkan tampilan.
class AdminRepository extends ChangeNotifier {
  AdminRepository({
    required this._service,
    required this._catalogRepository,
    AuthRepository? authRepository,
  }) : _authRepository = authRepository,
       _lastUserId = authRepository?.currentUser?.id {
    _authRepository?.addListener(_syncWithAuth);
  }

  static const int _maxAutoPages = 20;

  final AdminService _service;
  final CatalogRepository _catalogRepository;
  final AuthRepository? _authRepository;

  int? _lastUserId;
  int _productsVersion = 0;
  int _categoriesVersion = 0;
  int _unreadNotificationsCount = 0;

  int get productsVersion => _productsVersion;
  int get categoriesVersion => _categoriesVersion;
  int get unreadNotificationsCount => _unreadNotificationsCount;

  static String slugify(String input) {
    final normalized = input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return normalized;
  }

  Future<PagedResult<Category>> fetchCategories({int page = 1}) =>
      _catalogRepository.fetchCategories(page: page);

  Future<PagedResult<Category>> fetchAllCategories() =>
      _fetchAllPages((page) => fetchCategories(page: page));

  Future<PagedResult<Product>> fetchProducts({int page = 1}) =>
      _catalogRepository.fetchProducts(page: page);

  Future<PagedResult<Product>> fetchAllProducts() =>
      _fetchAllPages((page) => fetchProducts(page: page));

  Future<PagedResult<T>> _fetchAllPages<T>(
    Future<PagedResult<T>> Function(int page) fetchPage,
  ) async {
    final first = await fetchPage(1);
    final items = [...first.items];
    var current = first;
    var page = 1;

    while (current.hasNextPage && page < _maxAutoPages) {
      try {
        final next = await fetchPage(page + 1);
        if (next.items.isEmpty || next.currentPage <= current.currentPage) {
          break;
        }
        items.addAll(next.items);
        current = next;
        page = next.currentPage;
      } catch (_) {
        break;
      }
    }

    return PagedResult(items: items, pagination: first.pagination);
  }

  Future<PagedResult<Product>> searchProducts({
    required String keyword,
    int page = 1,
  }) => _catalogRepository.searchProducts(keyword: keyword, page: page);

  Future<Category?> createCategory({
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    final response = await _service.createCategory({
      'name': name,
      'slug': slug,
      'description': description,
      'is_active': isActive,
    });
    final created = _parseSingle(response.data, Category.fromJson);
    _categoriesVersion++;
    notifyListeners();
    return created;
  }

  Future<Category?> updateCategory(
    int id, {
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    final response = await _service.updateCategory(id, {
      'name': name,
      'slug': slug,
      'description': description,
      'is_active': isActive,
    });
    final updated = _parseSingle(response.data, Category.fromJson);
    _categoriesVersion++;
    notifyListeners();
    return updated;
  }

  Future<void> deleteCategory(int id) async {
    await _service.deleteCategory(id);
    _categoriesVersion++;
    notifyListeners();
  }

  Future<Product?> createProduct({
    required int categoryId,
    required String name,
    required String slug,
    required String sku,
    required double price,
    required int stock,
    double weight = 0,
    String? description,
    bool isActive = true,
    Uint8List? imageBytes,
    ImageFormat? imageFormat,
  }) async {
    final Object payload;
    if (imageBytes != null && imageFormat != null) {
      payload = FormData.fromMap({
        'category_id': categoryId,
        'name': name,
        'slug': slug,
        'sku': sku,
        'price': price,
        'stock': stock,
        'weight': weight,
        'description': ?description,
        'is_active': isActive ? 1 : 0,
        'image': _buildImagePart(imageBytes, imageFormat),
      });
    } else {
      payload = {
        'category_id': categoryId,
        'name': name,
        'slug': slug,
        'sku': sku,
        'price': price,
        'stock': stock,
        'weight': weight,
        'description': description,
        'is_active': isActive,
      };
    }
    final response = await _service.createProduct(payload);
    final created = _parseSingle(response.data, Product.fromJson);
    _productsVersion++;
    notifyListeners();
    return created;
  }

  Future<Product?> updateProduct(
    int id, {
    required int categoryId,
    required String name,
    required String slug,
    required String sku,
    required double price,
    required int stock,
    double weight = 0,
    String? description,
    bool isActive = true,
    Uint8List? imageBytes,
    ImageFormat? imageFormat,
  }) async {
    final response = (imageBytes != null && imageFormat != null)
        ? await _service.updateProductWithFormData(
            id,
            FormData.fromMap({
              '_method': 'PUT',
              'category_id': categoryId,
              'name': name,
              'slug': slug,
              'sku': sku,
              'price': price,
              'stock': stock,
              'weight': weight,
              'description': description ?? '',
              'is_active': isActive ? 1 : 0,
              'image': _buildImagePart(imageBytes, imageFormat),
            }),
          )
        : await _service.updateProduct(id, {
            'category_id': categoryId,
            'name': name,
            'slug': slug,
            'sku': sku,
            'price': price,
            'stock': stock,
            'weight': weight,
            'description': description,
            'is_active': isActive,
          });
    final updated = _parseSingle(response.data, Product.fromJson);
    _productsVersion++;
    notifyListeners();
    return updated;
  }

  MultipartFile _buildImagePart(Uint8List bytes, ImageFormat format) =>
      MultipartFile.fromBytes(
        bytes,
        filename: 'product.${format.extension}',
        contentType: DioMediaType('image', format.mimeSubtype),
      );

  Future<void> deleteProduct(int id) async {
    await _service.deleteProduct(id);
    _productsVersion++;
    notifyListeners();
  }

  Future<PagedResult<AdminNotification>> fetchNotifications({
    bool? isRead,
    int page = 1,
  }) async {
    final response = await _service.fetchNotifications(
      isRead: isRead,
      page: page,
    );
    final result = PagedResult(
      items: _parseList(response.data, AdminNotification.fromJson),
      pagination: response.pagination,
    );
    if (response.unreadCount case final count?) {
      if (_unreadNotificationsCount != count) {
        _unreadNotificationsCount = count;
        notifyListeners();
      }
    } else if (isRead == false && page == 1) {
      final count = result.pagination?.total ?? result.items.length;
      if (_unreadNotificationsCount != count) {
        _unreadNotificationsCount = count;
        notifyListeners();
      }
    }
    return result;
  }

  Future<PagedResult<ActivityHistory>> fetchHistories({int page = 1}) async {
    final response = await _service.fetchHistories(page: page);
    return PagedResult(
      items: _parseList(response.data, ActivityHistory.fromJson),
      pagination: response.pagination,
    );
  }

  T? _parseSingle<T>(
    Object? raw,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    if (raw is Map<String, dynamic>) return fromJson(raw);
    return null;
  }

  List<T> _parseList<T>(
    Object? raw,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    final List<Object?> list;
    if (raw is List) {
      list = raw;
    } else if (raw is Map<String, dynamic>) {
      final nested =
          raw['items'] ??
          raw['notifications'] ??
          raw['histories'] ??
          raw['data'];
      if (nested is List) {
        list = nested;
      } else {
        throw const ApiException('Respons server tidak dikenali.');
      }
    } else {
      throw const ApiException('Respons server tidak dikenali.');
    }

    return [
      for (final item in list)
        if (item is Map<String, dynamic>) fromJson(item),
    ];
  }

  void _syncWithAuth() {
    final nextUserId = _authRepository?.currentUser?.id;
    if (nextUserId == _lastUserId) return;
    _lastUserId = nextUserId;
    if (_unreadNotificationsCount != 0) {
      _unreadNotificationsCount = 0;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authRepository?.removeListener(_syncWithAuth);
    super.dispose();
  }
}

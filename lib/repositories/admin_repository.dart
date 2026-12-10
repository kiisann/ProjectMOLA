import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/network/api_exception.dart';
import '../core/utils/image_format.dart';
import '../models/activity_history.dart';
import '../models/admin_notification.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../services/admin_service.dart';
import 'catalog_repository.dart';

/// Mengelola data untuk fitur admin (CRUD kategori/produk, notifikasi,
/// dan riwayat aktivitas).
class AdminRepository {
  AdminRepository({
    required this._service,
    required this._catalogRepository,
  });

  final AdminService _service;
  final CatalogRepository _catalogRepository;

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

  Future<PagedResult<Product>> fetchProducts({int page = 1}) =>
      _catalogRepository.fetchProducts(page: page);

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
    return _parseSingle(response.data, Category.fromJson);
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
    return _parseSingle(response.data, Category.fromJson);
  }

  Future<void> deleteCategory(int id) => _service.deleteCategory(id);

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
    return _parseSingle(response.data, Product.fromJson);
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
    return _parseSingle(response.data, Product.fromJson);
  }

  MultipartFile _buildImagePart(Uint8List bytes, ImageFormat format) =>
      MultipartFile.fromBytes(
        bytes,
        filename: 'product.${format.extension}',
        contentType: DioMediaType('image', format.mimeSubtype),
      );

  Future<void> deleteProduct(int id) => _service.deleteProduct(id);

  Future<PagedResult<AdminNotification>> fetchNotifications({
    bool? isRead,
    int page = 1,
  }) async {
    final response = await _service.fetchNotifications(
      isRead: isRead,
      page: page,
    );
    return PagedResult(
      items: _parseList(response.data, AdminNotification.fromJson),
      pagination: response.pagination,
    );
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
}

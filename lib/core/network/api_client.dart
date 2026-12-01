import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'api_response.dart';

/// Pintu tunggal untuk semua request ke API. Header `api-key` dan token
/// ditambahkan otomatis.
///
/// Untuk upload file, kirim `FormData` sebagai `data`; Dio akan mengatur
/// `Content-Type` multipart beserta boundary-nya.
class ApiClient {
  ApiClient({required this._tokenStorage, this.onUnauthorized, Dio? dio})
    : _dio = dio ?? Dio() {
    _dio.options = _dio.options.copyWith(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      sendTimeout: ApiConfig.sendTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      headers: {'Accept': 'application/json', 'api-key': ApiConfig.apiKey},
    );
    _dio.interceptors.add(
      InterceptorsWrapper(onRequest: _attachToken, onError: _handleError),
    );
  }

  final Dio _dio;
  final TokenStorage _tokenStorage;

  /// Dipanggil saat server menolak token (kedaluwarsa atau sudah logout),
  /// misalnya untuk kembali ke halaman login.
  void Function()? onUnauthorized;

  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<Object?>(path, queryParameters: query));

  Future<ApiResponse> post(String path, {Object? data}) =>
      _send(() => _dio.post<Object?>(path, data: data));

  Future<ApiResponse> put(String path, {Object? data}) =>
      _send(() => _dio.put<Object?>(path, data: data));

  Future<ApiResponse> delete(String path) =>
      _send(() => _dio.delete<Object?>(path));

  Future<ApiResponse> _send(
    Future<Response<Object?>> Function() request,
  ) async {
    final Response<Object?> response;
    try {
      response = await request();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }

    final body = response.data;
    if (body is! Map<String, dynamic>) {
      throw ApiException(
        'Respons server tidak dikenali.',
        statusCode: response.statusCode,
      );
    }
    if (body['success'] == false) {
      throw ApiException(
        body['message'] as String? ?? 'Permintaan gagal.',
        statusCode: response.statusCode,
      );
    }
    return ApiResponse.fromJson(body);
  }

  Future<void> _attachToken(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await _tokenStorage.read();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    } catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  Future<void> _handleError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final sentToken = error.requestOptions.headers['Authorization'];
    final body = error.response?.data;
    // 401 juga dipakai untuk api-key yang salah, jadi pesannya ikut dicek.
    final tokenRejected =
        sentToken != null &&
        error.response?.statusCode == 401 &&
        body is Map &&
        body['message'] == 'Unauthenticated.';

    if (tokenRejected) {
      try {
        // Jangan hapus token baru bila ini balasan request lama.
        if (sentToken == 'Bearer ${await _tokenStorage.read()}') {
          await _tokenStorage.clear();
          onUnauthorized?.call();
        }
      } catch (_) {
        // Error asli dari server tetap diteruskan.
      }
    }
    handler.next(error);
  }
}

import 'package:dio/dio.dart';

/// Satu-satunya jenis error yang dilempar `ApiClient`, sehingga layar cukup
/// menampilkan [message].
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.errors = const {}});

  factory ApiException.fromDio(DioException error) {
    final statusCode = error.response?.statusCode;
    final body = error.response?.data;

    if (statusCode != null && statusCode >= 500) {
      return ApiException(
        'Server sedang bermasalah. Coba lagi nanti.',
        statusCode: statusCode,
      );
    }

    if (body is Map && body['message'] is String) {
      return ApiException(
        body['message'] as String,
        statusCode: statusCode,
        errors: _parseErrors(body['errors']),
      );
    }

    final message = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => 'Koneksi terlalu lama. Coba lagi.',
      DioExceptionType.connectionError =>
        'Tidak dapat terhubung ke server. Periksa koneksi internet.',
      DioExceptionType.badCertificate => 'Sertifikat server tidak valid.',
      DioExceptionType.cancel => 'Permintaan dibatalkan.',
      _ => 'Terjadi kesalahan. Coba lagi.',
    };
    return ApiException(message, statusCode: statusCode);
  }

  final String message;
  final int? statusCode;

  /// Error validasi per field (HTTP 422), misalnya `email`.
  final Map<String, List<String>> errors;

  /// Pesan pertama untuk [field], untuk ditampilkan di bawah input form.
  String? errorFor(String field) => errors[field]?.firstOrNull;

  static Map<String, List<String>> _parseErrors(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        if (entry.value is List)
          '${entry.key}': [for (final item in entry.value as List) '$item'],
    };
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

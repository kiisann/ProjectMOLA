/// Bentuk umum respons sukses dari API:
/// `{ "success": true, "message": "...", "data": ..., "pagination": {...} }`
class ApiResponse {
  const ApiResponse({this.message, this.data, this.pagination});

  factory ApiResponse.fromJson(Map<String, dynamic> json) {
    final pagination = json['pagination'];
    return ApiResponse(
      message: json['message'] as String?,
      data: json['data'],
      pagination: pagination is Map<String, dynamic>
          ? Pagination.fromJson(pagination)
          : null,
    );
  }

  final String? message;

  /// Isi `data`: bisa berupa Map, List, atau null, tergantung endpoint.
  final Object? data;

  /// Hanya ada pada endpoint yang berhalaman.
  final Pagination? pagination;
}

class Pagination {
  const Pagination({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) => Pagination(
    currentPage: json['current_page'] as int,
    perPage: json['per_page'] as int,
    total: json['total'] as int,
    lastPage: json['last_page'] as int,
  );

  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  bool get hasNextPage => currentPage < lastPage;
}

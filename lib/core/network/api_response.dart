/// Bentuk umum respons sukses dari API:
/// `{ "success": true, "message": "...", "data": ..., "pagination": {...} }`
class ApiResponse {
  const ApiResponse({
    this.message,
    this.data,
    this.pagination,
    this.unreadCount,
  });

  factory ApiResponse.fromJson(Map<String, dynamic> json) {
    final pagination = json['pagination'];
    final rawUnread = json['unread_count'];
    final unreadCount = switch (rawUnread) {
      int n => n,
      num n => n.toInt(),
      String s => int.tryParse(s),
      _ => null,
    };
    return ApiResponse(
      message: json['message'] as String?,
      data: json['data'],
      pagination: pagination is Map<String, dynamic>
          ? Pagination.fromJson(pagination)
          : null,
      unreadCount: unreadCount,
    );
  }

  final String? message;

  /// Isi `data`: bisa berupa Map, List, atau null, tergantung endpoint.
  final Object? data;

  /// Hanya ada pada endpoint yang berhalaman.
  final Pagination? pagination;

  /// Jumlah notifikasi belum dibaca yang dikirim top-level oleh `GET /notifications`.
  final int? unreadCount;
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

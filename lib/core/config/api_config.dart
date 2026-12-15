/// Konfigurasi koneksi ke Mola Store API.
///
/// Nilai default bisa diganti saat menjalankan aplikasi, misalnya:
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api`
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://mola.forloop.my.id/api',
  );

  /// Wajib dikirim di header `api-key` pada semua endpoint.
  ///
  /// Nilai default dipakai untuk pengembangan lokal. Untuk rilis produksi
  /// atau repository publik, oper nilainya saat build lewat
  /// `--dart-define=API_KEY=...`.
  static const String apiKey = String.fromEnvironment(
    'API_KEY',
    defaultValue: 'moL@-2026',
  );

  /// Alamat publik file yang disimpan server. API hanya mengirim path relatif
  /// seperti `avatars/budi.jpg`, sedangkan filenya ada di `/storage/...`.
  static String storageUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final origin = Uri.parse(baseUrl).replace(path: '').toString();
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    return '$origin/storage/$cleanPath';
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
}

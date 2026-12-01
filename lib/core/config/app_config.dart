/// Konfigurasi aplikasi di luar koneksi API.
abstract final class AppConfig {
  /// Nama aplikasi yang tampil ke pengguna. Nama di platform (ikon HP, tab
  /// browser, judul jendela) diatur terpisah di folder android/ios/web/dll.
  static const String appName = 'BFF Store';

  /// Versi aplikasi terendah yang masih boleh dipakai. Kosong berarti semua
  /// versi diizinkan. Contoh:
  /// `flutter run --dart-define=MIN_APP_VERSION=1.2.0`
  ///
  /// Mola Store API belum punya endpoint versi, jadi batas ini diatur saat
  /// build. Bila nanti endpoint tersedia, cukup ubah `VersionRepository`.
  static const String minAppVersion = String.fromEnvironment('MIN_APP_VERSION');

  /// Lama minimal splash screen tampil supaya tidak sekadar berkedip.
  static const Duration splashMinDuration = Duration(milliseconds: 1500);
}

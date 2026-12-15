abstract final class AppConfig {
  static const String appName = 'BFF Store';

  /// Batas versi minimum aplikasi, diatur via `--dart-define=MIN_APP_VERSION=1.2.0`.
  /// Kosong berarti semua versi diizinkan.
  static const String minAppVersion = String.fromEnvironment('MIN_APP_VERSION');

  static const Duration splashMinDuration = Duration(milliseconds: 1500);
}

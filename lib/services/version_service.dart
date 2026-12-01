import 'package:package_info_plus/package_info_plus.dart';

/// Membaca informasi versi aplikasi dari perangkat. Pengolahannya dilakukan
/// di `VersionRepository`.
class VersionService {
  /// Versi terpasang, misalnya `1.0.0` (tanpa nomor build).
  Future<String> fetchInstalledVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }
}

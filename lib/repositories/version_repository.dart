import '../models/app_version.dart';
import '../services/version_service.dart';

/// Menentukan apakah versi aplikasi yang terpasang masih boleh dipakai.
class VersionRepository {
  VersionRepository(this._service, {String minimumVersion = ''})
    : _minimumVersion = minimumVersion.trim();

  final VersionService _service;
  final String _minimumVersion;

  Future<VersionStatus> check() async {
    final current = await _service.fetchInstalledVersion();
    return VersionStatus(
      current: current,
      minimum: _minimumVersion.isEmpty ? null : _minimumVersion,
    );
  }
}

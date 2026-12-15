import 'package:package_info_plus/package_info_plus.dart';

class VersionService {
  Future<String> fetchInstalledVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }
}

import '../core/config/app_config.dart';
import '../models/app_version.dart';
import '../repositories/auth_repository.dart';
import '../repositories/version_repository.dart';
import 'base_view_model.dart';

enum SplashStep { version, session }

/// Pemeriksaan saat aplikasi dibuka: versi aplikasi dulu, lalu sesi login.
/// Setelah [isReady] bernilai true, tampilan pindah ke `AuthGate`.
class SplashViewModel extends BaseViewModel {
  SplashViewModel({
    required this._versionRepository,
    required this._authRepository,
    this.minDuration = AppConfig.splashMinDuration,
  });

  final VersionRepository _versionRepository;
  final AuthRepository _authRepository;

  /// Lama minimal splash tampil pada pemeriksaan pertama.
  final Duration minDuration;

  SplashStep _step = SplashStep.version;
  VersionStatus? _versionStatus;
  bool _isReady = false;

  SplashStep get step => _step;

  /// Versi terpasang, atau null bila belum terbaca.
  String? get appVersion => _versionStatus?.current;

  /// Versi terendah yang diizinkan, untuk ditampilkan saat harus update.
  String? get minimumVersion => _versionStatus?.minimum;

  bool get isUpdateRequired => !(_versionStatus?.isSupported ?? true);

  /// True bila pemeriksaan selesai dan aplikasi boleh lanjut.
  bool get isReady => _isReady;

  Future<void> start() => _run(_check, minDuration: minDuration);

  /// Mengulang pemeriksaan, misalnya setelah koneksi kembali.
  Future<void> retry() => _run(_check);

  /// Menyerah memulihkan sesi: hapus token lalu lanjut ke halaman login.
  Future<void> logout() => _run(_authRepository.logout);

  Future<void> _check() async {
    _setStep(SplashStep.version);
    final status = await _versionRepository.check();
    _versionStatus = status;
    if (!status.isSupported) return;

    _setStep(SplashStep.session);
    await _authRepository.restoreSession();
  }

  Future<void> _run(
    Future<void> Function() task, {
    Duration minDuration = Duration.zero,
  }) async {
    final success = await runTask(() async {
      await Future.wait([task(), Future<void>.delayed(minDuration)]);
    });
    if (success && !isUpdateRequired) {
      _isReady = true;
      notifyListeners();
    }
  }

  void _setStep(SplashStep step) {
    if (_step == step) return;
    _step = step;
    notifyListeners();
  }
}

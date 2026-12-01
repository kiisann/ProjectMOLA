import '../repositories/auth_repository.dart';
import 'base_view_model.dart';

/// Mengikuti status login supaya `AuthGate` berpindah antara halaman login
/// dan halaman utama saat pengguna masuk atau keluar.
class SessionViewModel extends BaseViewModel {
  SessionViewModel(this._repository) {
    _repository.addListener(notifyListeners);
  }

  final AuthRepository _repository;

  bool get isLoggedIn => _repository.currentUser != null;

  @override
  void dispose() {
    _repository.removeListener(notifyListeners);
    super.dispose();
  }
}

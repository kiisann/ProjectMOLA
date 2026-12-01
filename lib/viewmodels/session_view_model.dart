import '../repositories/auth_repository.dart';
import 'base_view_model.dart';

/// Menentukan halaman awal aplikasi berdasarkan status login.
class SessionViewModel extends BaseViewModel {
  SessionViewModel(this._repository) {
    _repository.addListener(notifyListeners);
  }

  final AuthRepository _repository;

  bool get isLoggedIn => _repository.currentUser != null;

  Future<bool> restore() => runTask(_repository.restoreSession);

  Future<bool> logout() => runTask(_repository.logout);

  @override
  void dispose() {
    _repository.removeListener(notifyListeners);
    super.dispose();
  }
}

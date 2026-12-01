import '../repositories/auth_repository.dart';
import 'base_view_model.dart';

class LoginViewModel extends BaseViewModel {
  LoginViewModel(this._repository);

  final AuthRepository _repository;

  Future<bool> login({required String email, required String password}) =>
      runTask(() => _repository.login(email: email.trim(), password: password));
}

import '../repositories/auth_repository.dart';
import 'base_view_model.dart';

class RegisterViewModel extends BaseViewModel {
  RegisterViewModel(this._repository);

  final AuthRepository _repository;

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) {
    final trimmedPhone = phone.trim();
    return runTask(
      () => _repository.register(
        name: name.trim(),
        email: email.trim(),
        phone: trimmedPhone.isEmpty ? null : trimmedPhone,
        password: password,
        passwordConfirmation: passwordConfirmation,
      ),
    );
  }
}

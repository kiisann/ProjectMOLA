import '../models/user.dart';
import '../repositories/auth_repository.dart';
import 'base_view_model.dart';

class HomeViewModel extends BaseViewModel {
  HomeViewModel(this._repository);

  final AuthRepository _repository;

  User? get user => _repository.currentUser;

  Future<bool> logout() => runTask(_repository.logout);
}

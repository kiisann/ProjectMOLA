import '../models/profile.dart';
import '../repositories/profile_repository.dart';
import 'base_view_model.dart';

/// Menyimpan perubahan data profil.
class EditProfileViewModel extends BaseViewModel {
  EditProfileViewModel(this._repository);

  final ProfileRepository _repository;

  UserProfile? _result;

  /// Profil terbaru setelah [save] berhasil.
  UserProfile? get result => _result;

  Future<bool> save({
    required String name,
    required String phone,
    required String fullName,
    required Gender? gender,
    required DateTime? birthDate,
    required String address,
    required String city,
    required String province,
    required String postalCode,
  }) => runTask(() async {
    _result = await _repository.update(
      name: name.trim(),
      phone: _orNull(phone),
      fullName: _orNull(fullName),
      gender: gender,
      birthDate: birthDate,
      address: _orNull(address),
      city: _orNull(city),
      province: _orNull(province),
      postalCode: _orNull(postalCode),
    );
  });

  static String? _orNull(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }
}

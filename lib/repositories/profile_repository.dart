import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../core/utils/formatters.dart';
import '../core/utils/image_format.dart';
import '../models/profile.dart';
import '../models/user.dart';
import '../services/profile_service.dart';
import 'auth_repository.dart';

/// Mengubah respons `ProfileService` menjadi `UserProfile`, dan menyamakan
/// data akun di `AuthRepository` supaya nama baru langsung tampil di mana pun.
///
/// Profil terakhir disimpan di [current] sehingga tampilan lain (misalnya
/// avatar di header katalog) ikut berubah saat foto atau data diperbarui.
class ProfileRepository extends ChangeNotifier {
  ProfileRepository({required this._service, required this._authRepository}) {
    _authRepository.addListener(_syncWithAuth);
  }

  final ProfileService _service;
  final AuthRepository _authRepository;

  UserProfile? _current;

  /// Profil terakhir milik pengguna yang sedang login, atau null bila belum
  /// dimuat. Profil pengguna sebelumnya (setelah ganti akun) tidak dipakai.
  UserProfile? get current {
    final current = _current;
    if (current == null) return null;
    return current.user.id == _authRepository.currentUser?.id ? current : null;
  }

  Future<UserProfile> fetch() async {
    final response = await _service.fetchProfile();
    final result = _parse(response.data);
    if (result == null) {
      throw const ApiException('Respons server tidak dikenali.');
    }
    return _remember(result);
  }

  /// Field kosong dikirim sebagai null sehingga isinya terhapus di server.
  Future<UserProfile> update({
    required String name,
    String? phone,
    String? fullName,
    Gender? gender,
    DateTime? birthDate,
    String? address,
    String? city,
    String? province,
    String? postalCode,
  }) async {
    final response = await _service.updateProfile({
      'name': name,
      'phone': phone,
      'full_name': fullName,
      'gender': gender?.apiValue,
      'birth_date': birthDate == null ? null : Formatters.apiDate(birthDate),
      'address': address,
      'city': city,
      'province': province,
      'postal_code': postalCode,
    });
    return _resultOrRefetch(response.data);
  }

  Future<UserProfile> uploadAvatar(Uint8List bytes, ImageFormat format) async {
    final response = await _service.uploadAvatar(bytes, format);
    return _resultOrRefetch(response.data);
  }

  Future<UserProfile> deleteAvatar() async {
    final response = await _service.deleteAvatar();
    return _resultOrRefetch(response.data);
  }

  /// Bentuk respons perubahan tidak didokumentasikan. Bila tidak berisi profil
  /// lengkap, data terbaru diambil ulang dari server.
  Future<UserProfile> _resultOrRefetch(Object? data) async {
    final result = _parse(data);
    return result == null ? fetch() : _remember(result);
  }

  UserProfile? _parse(Object? data) {
    if (data case {'user': final Map<String, dynamic> user}) {
      final profile = data['profile'];
      return UserProfile(
        user: User.fromJson(user),
        profile: profile is Map<String, dynamic>
            ? Profile.fromJson(profile)
            : const Profile(),
      );
    }
    return null;
  }

  UserProfile _remember(UserProfile result) {
    _authRepository.updateCurrentUser(result.user);
    _current = result;
    notifyListeners();
    return result;
  }

  void _syncWithAuth() {
    final current = _current;
    if (current != null && current.user.id != _authRepository.currentUser?.id) {
      _current = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authRepository.removeListener(_syncWithAuth);
    super.dispose();
  }
}

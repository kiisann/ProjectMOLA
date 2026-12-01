import 'dart:typed_data';

import '../core/network/api_exception.dart';
import '../core/utils/image_format.dart';
import '../models/profile.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';
import 'base_view_model.dart';

/// Mengelola halaman profil: memuat data, mengganti atau menghapus foto,
/// dan logout.
class ProfileViewModel extends BaseViewModel {
  ProfileViewModel({required this._repository, required this._authRepository}) {
    _authRepository.addListener(notifyListeners);
  }

  /// Batas dari API: maksimal 2 MB, format JPG/JPEG/PNG/WEBP.
  static const int maxAvatarBytes = 2 * 1024 * 1024;

  final ProfileRepository _repository;
  final AuthRepository _authRepository;

  UserProfile? _data;
  bool _isAvatarBusy = false;

  /// Sebelum profil termuat, memakai data akun dari login.
  User? get user => _data?.user ?? _authRepository.currentUser;
  Profile get profile => _data?.profile ?? const Profile();
  bool get hasLoaded => _data != null;

  /// True selama foto diunggah atau dihapus.
  bool get isAvatarBusy => _isAvatarBusy;

  Future<bool> load() => runTask(() async {
    _data = await _repository.fetch();
  });

  /// Dipakai setelah halaman edit berhasil menyimpan.
  void replace(UserProfile data) {
    _data = data;
    notifyListeners();
  }

  Future<bool> uploadAvatar(Uint8List bytes) => _avatarTask(() async {
    final format = ImageFormat.detect(bytes);
    if (format == null) {
      throw const ApiException('Format foto harus JPG, PNG, atau WEBP.');
    }
    if (bytes.length > maxAvatarBytes) {
      throw const ApiException('Ukuran foto maksimal 2 MB.');
    }
    return _repository.uploadAvatar(bytes, format);
  });

  Future<bool> deleteAvatar() => _avatarTask(_repository.deleteAvatar);

  Future<bool> logout() => runTask(_authRepository.logout);

  Future<bool> _avatarTask(Future<UserProfile> Function() task) async {
    _isAvatarBusy = true;
    final success = await runTask(() async {
      _data = await task();
    });
    _isAvatarBusy = false;
    notifyListeners();
    return success;
  }

  @override
  void dispose() {
    _authRepository.removeListener(notifyListeners);
    super.dispose();
  }
}

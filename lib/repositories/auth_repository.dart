import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../core/storage/token_storage.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

/// Satu-satunya sumber data sesi login. Mengubah respons service menjadi model,
/// menyimpan token, dan memberi tahu pendengar saat pengguna masuk atau keluar.
class AuthRepository extends ChangeNotifier {
  AuthRepository({required this._service, required this._tokenStorage});

  final AuthService _service;
  final TokenStorage _tokenStorage;

  User? _currentUser;

  /// Null bila belum login.
  User? get currentUser => _currentUser;

  bool get isLoggedIn => _currentUser != null;

  bool get isAdmin => _currentUser?.isAdmin ?? false;

  /// Membuat akun baru. API tidak mengembalikan token, jadi pengguna tetap
  /// harus login setelahnya.
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? phone,
  }) async {
    await _service.register(
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      phone: phone,
    );
  }

  Future<void> login({required String email, required String password}) async {
    final response = await _service.login(email: email, password: password);

    if (response.data case {
      'token': final String token,
      'user': final Map<String, dynamic> user,
    }) {
      final loggedInUser = User.fromJson(user);
      await _tokenStorage.save(token);
      _setUser(loggedInUser);
    } else {
      throw const ApiException('Respons server tidak dikenali.');
    }
  }

  /// Memulihkan sesi dari token tersimpan. Bila token ditolak server, selesai
  /// tanpa error dan pengguna dianggap belum login. Error lain (misalnya tidak
  /// ada internet) dilempar, dan token tetap disimpan.
  Future<void> restoreSession() async {
    if (await _tokenStorage.read() == null) return;

    try {
      final response = await _service.fetchProfile();
      if (response.data case {'user': final Map<String, dynamic> user}) {
        _setUser(User.fromJson(user));
      } else {
        throw const ApiException('Respons server tidak dikenali.');
      }
    } on ApiException {
      // ApiClient sudah menghapus token bila server menolaknya.
      if (await _tokenStorage.read() != null) rethrow;
    }
  }

  /// Keluar dari perangkat ini. Token tetap dihapus walaupun server tidak bisa
  /// dihubungi, supaya pengguna tidak tertahan dalam keadaan login.
  Future<void> logout() async {
    try {
      await _service.logout();
    } on ApiException catch (error) {
      debugPrint('Logout di server gagal: $error');
    }
    await _tokenStorage.clear();
    _setUser(null);
  }

  /// Memperbarui data pengguna setelah profil diubah. Diabaikan bila pengguna
  /// sudah logout atau datanya milik akun lain, supaya respons yang datang
  /// terlambat tidak membuat pengguna login kembali.
  void updateCurrentUser(User user) {
    if (_currentUser?.id != user.id) return;
    _setUser(user);
  }

  /// Dipanggil `ApiClient` saat token ditolak server.
  void expireSession() => _setUser(null);

  void _setUser(User? user) {
    if (_currentUser == user) return;
    _currentUser = user;
    notifyListeners();
  }
}

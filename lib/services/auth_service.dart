import '../core/network/api_client.dart';
import '../core/network/api_response.dart';

/// Pemanggilan endpoint autentikasi. Hanya mengirim request; pengolahan data
/// dilakukan di `AuthRepository`.
class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  Future<ApiResponse> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? phone,
  }) => _api.post(
    '/register',
    data: {
      'name': name,
      'email': email,
      'phone': ?phone,
      'password': password,
      'password_confirmation': passwordConfirmation,
    },
  );

  Future<ApiResponse> login({
    required String email,
    required String password,
  }) => _api.post('/login', data: {'email': email, 'password': password});

  Future<ApiResponse> logout() => _api.post('/logout');

  /// Data pengguna pemilik token yang sedang dipakai.
  Future<ApiResponse> fetchProfile() => _api.get('/profile');
}

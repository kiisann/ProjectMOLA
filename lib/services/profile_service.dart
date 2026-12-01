import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_response.dart';
import '../core/utils/image_format.dart';

/// Pemanggilan endpoint profil. Hanya mengirim request; pengolahan data
/// dilakukan di `ProfileRepository`.
class ProfileService {
  ProfileService(this._api);

  final ApiClient _api;

  Future<ApiResponse> fetchProfile() => _api.get('/profile');

  /// Field yang tidak dikirim tidak diubah server.
  Future<ApiResponse> updateProfile(Map<String, Object?> data) =>
      _api.put('/profile', data: data);

  /// Mengirim foto sebagai form-data dengan field `avatar`. Memakai bytes
  /// (bukan path) supaya juga jalan di web.
  Future<ApiResponse> uploadAvatar(Uint8List bytes, ImageFormat format) {
    final file = MultipartFile.fromBytes(
      bytes,
      filename: 'avatar.${format.extension}',
      contentType: DioMediaType('image', format.mimeSubtype),
    );
    return _api.post(
      '/profile/avatar',
      data: FormData.fromMap({'avatar': file}),
    );
  }

  Future<ApiResponse> deleteAvatar() => _api.delete('/profile/avatar');
}

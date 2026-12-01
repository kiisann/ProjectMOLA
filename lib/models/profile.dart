import '../core/config/api_config.dart';
import 'user.dart';

enum Gender {
  male('male', 'Laki-laki'),
  female('female', 'Perempuan');

  const Gender(this.apiValue, this.label);

  /// Nilai yang dikirim dan diterima API.
  final String apiValue;

  /// Teks untuk ditampilkan.
  final String label;

  static Gender? fromApi(Object? value) {
    for (final gender in values) {
      if (gender.apiValue == value) return gender;
    }
    return null;
  }
}

/// Data diri pengguna dari `GET /profile`. Semua field boleh kosong karena
/// akun baru belum mengisinya.
class Profile {
  const Profile({
    this.fullName,
    this.gender,
    this.birthDate,
    this.avatar,
    this.avatarUrl,
    this.address,
    this.city,
    this.province,
    this.postalCode,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    final avatar = _text(json['avatar']);
    return Profile(
      fullName: _text(json['full_name']),
      gender: Gender.fromApi(json['gender']),
      birthDate: DateTime.tryParse(_text(json['birth_date']) ?? ''),
      avatar: avatar,
      avatarUrl:
          _text(json['avatar_url']) ??
          (avatar == null ? null : ApiConfig.storageUrl(avatar)),
      address: _text(json['address']),
      city: _text(json['city']),
      province: _text(json['province']),
      postalCode: _text(json['postal_code']),
    );
  }

  final String? fullName;
  final Gender? gender;
  final DateTime? birthDate;

  /// Path file di server, misalnya `avatars/budi.jpg`.
  final String? avatar;

  /// URL lengkap untuk menampilkan [avatar].
  final String? avatarUrl;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;

  bool get hasAvatar => avatarUrl != null;

  /// Teks kosong dianggap tidak diisi.
  static String? _text(Object? value) {
    if (value == null) return null;
    final text = '$value'.trim();
    return text.isEmpty ? null : text;
  }
}

/// Gabungan data akun (`user`) dan data diri (`profile`).
class UserProfile {
  const UserProfile({required this.user, this.profile = const Profile()});

  final User user;
  final Profile profile;
}

/// Data akun pengguna dari API.
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as int,
    name: json['name'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String?,
    role: json['role'] as String?,
  );

  final int id;
  final String name;
  final String email;

  /// Tidak selalu dikirim server (misalnya pada respons login).
  final String? phone;
  final String? role;

  bool get isAdmin => role?.toLowerCase() == 'admin';
}

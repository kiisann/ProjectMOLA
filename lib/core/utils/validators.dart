/// Pengecekan input form sebelum dikirim. Aturan lengkapnya tetap diperiksa
/// server.
abstract final class Validators {
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? required(String? value, String label) =>
      (value == null || value.trim().isEmpty) ? '$label wajib diisi.' : null;

  static String? email(String? value) =>
      required(value, 'Email') ??
      (_email.hasMatch(value!.trim()) ? null : 'Format email tidak valid.');

  /// Password tidak di-trim karena spasi bisa menjadi bagian darinya.
  static String? password(String? value) =>
      (value == null || value.isEmpty) ? 'Password wajib diisi.' : null;

  static String? passwordConfirmation(String? value, String password) {
    if (value == null || value.isEmpty) return 'Ulangi password.';
    return value == password ? null : 'Password tidak sama.';
  }
}

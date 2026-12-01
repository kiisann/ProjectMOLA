import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Menyimpan token login secara terenkripsi di perangkat.
class TokenStorage {
  TokenStorage([this._storage = const FlutterSecureStorage()]);

  static const String _key = 'auth_token';

  final FlutterSecureStorage _storage;

  Future<String?> read() => _storage.read(key: _key);

  Future<void> save(String token) => _storage.write(key: _key, value: token);

  Future<void> clear() => _storage.delete(key: _key);
}

import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';

/// Induk untuk ViewModel yang memanggil API: mengurus status loading dan error
/// supaya tidak ditulis ulang di setiap fitur.
abstract class BaseViewModel extends ChangeNotifier {
  bool _isLoading = false;
  bool _isDisposed = false;
  ApiException? _error;

  bool get isLoading => _isLoading;

  /// Pesan error dari aksi terakhir, atau null bila berhasil.
  String? get errorMessage => _error?.message;

  /// Error validasi untuk satu input form, misalnya `email`.
  String? fieldError(String field) => _error?.errorFor(field);

  /// True bila error berasal dari validasi input.
  bool get hasFieldErrors => _error?.errors.isNotEmpty ?? false;

  /// Menghapus error, misalnya saat pengguna mulai memperbaiki input.
  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  /// Menjalankan [task] sambil mengatur loading dan error. Mengembalikan true
  /// bila berhasil. Panggilan saat masih loading diabaikan (false), sehingga
  /// tombol yang ditekan dua kali tidak mengirim dua request.
  @protected
  Future<bool> runTask(Future<void> Function() task) async {
    if (_isLoading) return false;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await task();
      return true;
    } on ApiException catch (error) {
      _error = error;
      return false;
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      _error = const ApiException('Terjadi kesalahan. Coba lagi.');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Aman dipanggil walaupun halaman sudah ditutup saat request belum selesai.
  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}

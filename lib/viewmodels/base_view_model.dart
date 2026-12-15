import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';

abstract class BaseViewModel extends ChangeNotifier {
  bool _isLoading = false;
  bool _isDisposed = false;
  ApiException? _error;

  bool get isLoading => _isLoading;
  String? get errorMessage => _error?.message;
  String? fieldError(String field) => _error?.errorFor(field);
  bool get hasFieldErrors => _error?.errors.isNotEmpty ?? false;

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  /// Mengabaikan panggilan baru selama masih loading agar tidak mengirim request ganda.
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

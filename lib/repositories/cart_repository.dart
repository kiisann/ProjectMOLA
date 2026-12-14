import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/cart.dart';
import '../services/cart_service.dart';
import 'auth_repository.dart';

/// Mengelola data keranjang aktif pengguna dan menyinkronkannya ke seluruh
/// tampilan (tab Keranjang, badge navigasi, dan detail produk).
class CartRepository extends ChangeNotifier {
  CartRepository({required this._service, required this._authRepository}) {
    _authRepository.addListener(_onAuthChanged);
  }

  final CartService _service;
  final AuthRepository _authRepository;

  Cart? _current;
  int? _ownerUserId;

  /// Keranjang terakhir milik pengguna yang sedang login, atau null bila belum
  /// dimuat / pengguna belum login.
  Cart? get current {
    final userId = _authRepository.currentUser?.id;
    if (userId == null || _ownerUserId != userId) return null;
    return _current;
  }

  /// Jumlah total item di keranjang pengguna yang sedang login.
  int get totalItems => current?.totalItems ?? 0;

  Future<Cart> fetch() async {
    final userId = _authRepository.currentUser?.id;
    final response = await _service.fetchCart();
    final cart = _parse(response.data);
    if (cart == null) {
      throw const ApiException('Respons server tidak dikenali.');
    }
    return _remember(cart, userId);
  }

  Future<Cart> addItem({required int productId, int quantity = 1}) async {
    final userId = _authRepository.currentUser?.id;
    final response = await _service.addItem(
      productId: productId,
      quantity: quantity,
    );
    return _resultOrRefetch(response.data, userId);
  }

  Future<Cart> updateItem(int itemId, {required int quantity}) async {
    final userId = _authRepository.currentUser?.id;
    final response = await _service.updateItem(itemId, quantity: quantity);
    return _resultOrRefetch(response.data, userId);
  }

  Future<Cart> removeItem(int itemId) async {
    final userId = _authRepository.currentUser?.id;
    final response = await _service.removeItem(itemId);
    return _resultOrRefetch(response.data, userId);
  }

  Future<Cart> clear() async {
    final userId = _authRepository.currentUser?.id;
    final response = await _service.clearCart();
    return _resultOrRefetch(response.data, userId);
  }

  Future<Cart> _resultOrRefetch(Object? data, int? userId) async {
    final cart = _parse(data);
    return cart == null ? fetch() : _remember(cart, userId);
  }

  Cart? _parse(Object? data) {
    if (data is Map<String, dynamic> && data.containsKey('items')) {
      try {
        return Cart.fromJson(data);
      } on FormatException {
        return null;
      } on TypeError {
        return null;
      }
    }
    return null;
  }

  Cart _remember(Cart cart, int? userId) {
    // Abaikan respons terlambat bila pengguna sudah logout atau berganti akun.
    if (userId != null && _authRepository.currentUser?.id != userId) {
      return cart;
    }
    _current = cart;
    _ownerUserId = _authRepository.currentUser?.id;
    notifyListeners();
    return cart;
  }

  void _onAuthChanged() {
    final userId = _authRepository.currentUser?.id;
    if (userId == null || _ownerUserId != userId) {
      if (_current != null || _ownerUserId != null) {
        _current = null;
        _ownerUserId = null;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _authRepository.removeListener(_onAuthChanged);
    super.dispose();
  }
}

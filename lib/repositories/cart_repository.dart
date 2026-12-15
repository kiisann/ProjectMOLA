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
  int? _optimisticTotalItems;
  int _requestSeq = 0;
  int _appliedSeq = 0;
  int _mutationSeq = 0;
  bool _disposed = false;

  /// Keranjang terakhir milik pengguna yang sedang login, atau null bila belum
  /// dimuat / pengguna belum login.
  Cart? get current {
    final userId = _authRepository.currentUser?.id;
    if (userId == null || _ownerUserId != userId) return null;
    return _current;
  }

  /// Jumlah total item di keranjang pengguna yang sedang login.
  int get totalItems => _optimisticTotalItems ?? current?.totalItems ?? 0;

  /// Mengatur pratinjau jumlah item pada badge navigasi sebelum respons
  /// backend selesai disinkronkan.
  void setOptimisticTotalItems(int? count) {
    if (_disposed || _optimisticTotalItems == count) return;
    _optimisticTotalItems = count;
    notifyListeners();
  }

  Future<Cart> fetch() async {
    final seq = ++_requestSeq;
    final userId = _authRepository.currentUser?.id;
    final response = await _service.fetchCart();
    final cart = _parse(response.data);
    if (cart == null) {
      throw const ApiException('Respons server tidak dikenali.');
    }
    return _remember(cart, userId, seq, isFetch: true);
  }

  Future<Cart> addItem({required int productId, int quantity = 1}) async {
    final seq = ++_requestSeq;
    _mutationSeq = seq;
    final userId = _authRepository.currentUser?.id;
    final response = await _service.addItem(
      productId: productId,
      quantity: quantity,
    );
    return _resultOrRefetch(response.data, userId, seq);
  }

  Future<Cart> updateItem(int itemId, {required int quantity}) async {
    final seq = ++_requestSeq;
    _mutationSeq = seq;
    final userId = _authRepository.currentUser?.id;
    final response = await _service.updateItem(itemId, quantity: quantity);
    return _resultOrRefetch(response.data, userId, seq);
  }

  Future<Cart> removeItem(int itemId) async {
    final seq = ++_requestSeq;
    _mutationSeq = seq;
    final userId = _authRepository.currentUser?.id;
    final response = await _service.removeItem(itemId);
    return _resultOrRefetch(response.data, userId, seq);
  }

  Future<Cart> clear() async {
    final seq = ++_requestSeq;
    _mutationSeq = seq;
    final userId = _authRepository.currentUser?.id;
    final response = await _service.clearCart();
    return _resultOrRefetch(response.data, userId, seq);
  }

  Future<Cart> _resultOrRefetch(Object? data, int? userId, int seq) async {
    final cart = _parse(data);
    if (cart != null) {
      return _remember(cart, userId, seq);
    }
    return _refetchForMutation(userId, seq);
  }

  Future<Cart> _refetchForMutation(int? userId, int seq) async {
    final response = await _service.fetchCart();
    final cart = _parse(response.data);
    if (cart == null) {
      throw const ApiException('Respons server tidak dikenali.');
    }
    return _remember(cart, userId, seq);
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

  Cart _remember(Cart cart, int? userId, int seq, {bool isFetch = false}) {
    // Abaikan respons terlambat bila pengguna sudah logout atau berganti akun.
    if (userId != null && _authRepository.currentUser?.id != userId) {
      return cart;
    }
    // Abaikan respons lama yang tiba setelah respons lebih baru sudah diterapkan,
    // serta GET /cart yang dimulai sebelum mutasi (POST/PUT/DELETE).
    if (seq < _appliedSeq || (isFetch && seq < _mutationSeq)) {
      return cart;
    }
    _appliedSeq = seq;
    _current = cart;
    _ownerUserId = _authRepository.currentUser?.id;
    if (!_disposed) notifyListeners();
    return cart;
  }

  void _onAuthChanged() {
    final userId = _authRepository.currentUser?.id;
    if (userId == null || _ownerUserId != userId) {
      final hadState =
          _current != null ||
          _ownerUserId != null ||
          _optimisticTotalItems != null ||
          _appliedSeq != 0 ||
          _mutationSeq != 0;
      _current = null;
      _ownerUserId = null;
      _optimisticTotalItems = null;
      _appliedSeq = 0;
      _mutationSeq = 0;
      if (hadState && !_disposed) {
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _authRepository.removeListener(_onAuthChanged);
    super.dispose();
  }
}

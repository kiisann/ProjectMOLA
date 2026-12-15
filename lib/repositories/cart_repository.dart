import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/cart.dart';
import '../services/cart_service.dart';
import 'auth_repository.dart';
import 'catalog_repository.dart';

/// Mengelola data keranjang aktif pengguna dan menyinkronkannya ke seluruh
/// tampilan (tab Keranjang, badge navigasi, dan detail produk).
class CartRepository extends ChangeNotifier {
  CartRepository({
    required this._service,
    required this._authRepository,
    this._catalogRepository,
  }) {
    _authRepository.addListener(_onAuthChanged);
  }

  final CartService _service;
  final AuthRepository _authRepository;
  final CatalogRepository? _catalogRepository;

  Cart? _current;
  int? _ownerUserId;
  int? _optimisticProductCount;
  final Map<int, int> _productStocks = <int, int>{};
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

  /// Jumlah total unit item di keranjang pengguna yang sedang login.
  int get totalItems => current?.totalItems ?? 0;

  /// Banyaknya jenis/baris produk di keranjang pengguna yang sedang login
  /// (dipakai untuk badge navigasi).
  int get productCount => _optimisticProductCount ?? current?.productCount ?? 0;

  /// Jumlah kuantitas suatu produk yang saat ini sudah berada di keranjang.
  int quantityForProduct(int productId) {
    final items = current?.items;
    if (items == null) return 0;
    var total = 0;
    for (final item in items) {
      if (item.product.id == productId) {
        total += item.quantity;
      }
    }
    return total;
  }

  /// Stok terakhir yang diketahui untuk suatu produk, atau null bila belum
  /// tersedia.
  int? stockForProduct(int productId) => _productStocks[productId];

  /// Menyimpan informasi stok produk terbaru (misalnya dari detail produk atau
  /// sinkronisasi katalog).
  void rememberProductStock(int productId, int stock) {
    if (_disposed || productId <= 0 || _productStocks[productId] == stock) {
      return;
    }
    _productStocks[productId] = stock;
    notifyListeners();
  }

  /// Mengatur pratinjau jumlah jenis produk pada badge navigasi sebelum respons
  /// backend selesai disinkronkan.
  void setOptimisticProductCount(int? count) {
    if (_disposed || _optimisticProductCount == count) return;
    _optimisticProductCount = count;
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
    final remembered = _remember(cart, userId, seq, isFetch: true);
    if (identical(_current, remembered)) {
      await syncProductStocks(remembered);
    }
    return remembered;
  }

  /// Mengambil stok terbaru untuk setiap produk aktif di keranjang karena
  /// endpoint `GET /cart` belum menyertakan field `stock`.
  Future<void> syncProductStocks([Cart? targetCart]) async {
    final catalog = _catalogRepository;
    final cart = targetCart ?? current;
    if (catalog == null || cart == null || cart.items.isEmpty) return;

    final productIds = <int>{
      for (final item in cart.items)
        if (!item.product.isMissing && item.product.id > 0) item.product.id,
    };
    if (productIds.isEmpty) return;

    var changed = false;
    await Future.wait([
      for (final productId in productIds)
        catalog
            .fetchProductDetail(productId)
            .then((product) {
              if (_disposed) return;
              if (_productStocks[productId] != product.stock) {
                _productStocks[productId] = product.stock;
                changed = true;
              }
            })
            .catchError((Object _) {
              // Gagal mengambil stok satu produk tidak boleh menggagalkan tampilan keranjang.
            }),
    ]);

    if (changed && !_disposed) {
      notifyListeners();
    }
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
    for (final item in cart.items) {
      if (item.product.stock case final stock? when item.product.id > 0) {
        _productStocks[item.product.id] = stock;
      }
    }
    if (!_disposed) notifyListeners();
    return cart;
  }

  void _onAuthChanged() {
    final userId = _authRepository.currentUser?.id;
    if (userId == null || _ownerUserId != userId) {
      final hadState =
          _current != null ||
          _ownerUserId != null ||
          _optimisticProductCount != null ||
          _productStocks.isNotEmpty ||
          _appliedSeq != 0 ||
          _mutationSeq != 0;
      _current = null;
      _ownerUserId = null;
      _optimisticProductCount = null;
      _productStocks.clear();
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

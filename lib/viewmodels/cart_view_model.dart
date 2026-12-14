import 'dart:async';

import '../core/network/api_exception.dart';
import '../models/cart.dart';
import '../repositories/cart_repository.dart';
import 'base_view_model.dart';

/// Mengelola tampilan keranjang belanja dengan pembaruan UI instan (optimistic)
/// dan debounce pada ubah kuantitas, sementara penyimpanan database serta
/// perhitungan subtotal/total tetap sepenuhnya dikerjakan backend.
class CartViewModel extends BaseViewModel {
  CartViewModel(
    this._repository, {
    this.quantityDebounce = const Duration(milliseconds: 300),
  }) {
    _repository.addListener(notifyListeners);
  }

  final CartRepository _repository;

  /// Jeda singkat untuk menggabungkan ketukan `+`/`-` beruntun menjadi satu
  /// request `PUT /cart/items/{id}`.
  final Duration quantityDebounce;

  final Map<int, int> _pendingQuantities = <int, int>{};
  final Map<int, Timer> _quantityTimers = <int, Timer>{};
  final Set<int> _pendingRemovedIds = <int>{};
  bool _pendingClear = false;
  String? _actionError;

  Cart? get cart => _repository.current;

  List<CartItem> get items {
    if (_pendingClear) return const [];
    final serverItems = cart?.items ?? const [];
    if (_pendingRemovedIds.isEmpty) return serverItems;
    return [
      for (final item in serverItems)
        if (!_pendingRemovedIds.contains(item.id)) item,
    ];
  }

  int get totalItems {
    if (_pendingClear) return 0;
    if (_pendingQuantities.isEmpty && _pendingRemovedIds.isEmpty) {
      return cart?.totalItems ?? 0;
    }
    var total = 0;
    for (final item in items) {
      total += displayQuantity(item);
    }
    return total;
  }

  double get totalPrice {
    if (_pendingClear) return 0;
    if (_pendingQuantities.isEmpty && _pendingRemovedIds.isEmpty) {
      return cart?.totalPrice ?? 0;
    }
    var total = 0.0;
    for (final item in items) {
      total += displaySubtotal(item);
    }
    return total;
  }

  bool get hasLoaded => cart != null;
  String? get actionError => _actionError;

  /// Kuantitas yang ditampilkan di UI: memakai nilai terbaru yang baru diketuk
  /// pengguna sebelum respons backend kembali.
  int displayQuantity(CartItem item) =>
      _pendingQuantities[item.id] ?? item.quantity;

  /// Subtotal yang ditampilkan di UI: pratinjau sementara selama perubahan
  /// belum selesai disinkronkan, lalu kembali memakai angka resmi dari backend.
  double displaySubtotal(CartItem item) {
    final pendingQty = _pendingQuantities[item.id];
    if (pendingQty == null) return item.subtotal;
    return item.price * pendingQty;
  }

  Future<bool> load() => runTask(() async {
    await _repository.fetch();
  });

  Future<bool> refresh() => load();

  void increment(CartItem item) =>
      updateQuantity(item.id, displayQuantity(item) + 1);

  void decrement(CartItem item) {
    final currentQty = displayQuantity(item);
    if (currentQty <= 1) return;
    updateQuantity(item.id, currentQty - 1);
  }

  void updateQuantity(int itemId, int quantity) {
    if (quantity < 1) return;
    _actionError = null;
    _pendingQuantities[itemId] = quantity;
    notifyListeners();

    _quantityTimers[itemId]?.cancel();
    _quantityTimers[itemId] = Timer(quantityDebounce, () {
      _quantityTimers.remove(itemId);
      _commitQuantity(itemId);
    });
  }

  Future<void> _commitQuantity(int itemId) async {
    final targetQty = _pendingQuantities[itemId];
    if (targetQty == null || _pendingRemovedIds.contains(itemId) || _pendingClear) {
      return;
    }

    try {
      await _repository.updateItem(itemId, quantity: targetQty);
      if (_pendingQuantities[itemId] == targetQty) {
        _pendingQuantities.remove(itemId);
      }
      notifyListeners();
    } on ApiException catch (error) {
      if (_pendingQuantities[itemId] == targetQty) {
        _pendingQuantities.remove(itemId);
      }
      _actionError = error.message;
      notifyListeners();
    } catch (_) {
      if (_pendingQuantities[itemId] == targetQty) {
        _pendingQuantities.remove(itemId);
      }
      _actionError = 'Gagal memperbarui jumlah item. Coba lagi.';
      notifyListeners();
    }
  }

  Future<bool> removeItem(int itemId) async {
    _quantityTimers.remove(itemId)?.cancel();
    _pendingQuantities.remove(itemId);
    _pendingRemovedIds.add(itemId);
    _actionError = null;
    notifyListeners();

    try {
      await _repository.removeItem(itemId);
      _pendingRemovedIds.remove(itemId);
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _pendingRemovedIds.remove(itemId);
      _actionError = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _pendingRemovedIds.remove(itemId);
      _actionError = 'Gagal menghapus item. Coba lagi.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> clearCart() async {
    for (final timer in _quantityTimers.values) {
      timer.cancel();
    }
    _quantityTimers.clear();
    _pendingQuantities.clear();
    _pendingClear = true;
    _actionError = null;
    notifyListeners();

    try {
      await _repository.clear();
      _pendingClear = false;
      _pendingRemovedIds.clear();
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _pendingClear = false;
      _actionError = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _pendingClear = false;
      _actionError = 'Gagal mengosongkan keranjang. Coba lagi.';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    for (final timer in _quantityTimers.values) {
      timer.cancel();
    }
    _quantityTimers.clear();
    _repository.removeListener(notifyListeners);
    super.dispose();
  }
}

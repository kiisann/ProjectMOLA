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
  String? _operationError;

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

  bool get _hasPendingChanges =>
      _pendingClear ||
      _pendingQuantities.isNotEmpty ||
      _pendingRemovedIds.isNotEmpty;

  int get productCount => items.length;

  int get totalItems {
    if (_pendingClear) return 0;
    if (!_hasPendingChanges) {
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
    if (!_hasPendingChanges) {
      return cart?.totalPrice ?? 0;
    }
    var total = 0.0;
    for (final item in items) {
      total += displaySubtotal(item);
    }
    return total;
  }

  bool get hasLoaded => cart != null;

  /// Error dari sinkronisasi ubah kuantitas di latar belakang (ditampilkan di
  /// banner halaman keranjang).
  String? get actionError => _actionError;

  /// Error dari aksi eksplisit seperti hapus item atau kosongkan keranjang
  /// (ditampilkan via SnackBar agar tidak ganda dengan banner).
  String? get operationError => _operationError;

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

  /// Stok terakhir yang diketahui untuk item ini (dari respons keranjang atau
  /// sinkronisasi katalog), atau null bila belum tersedia.
  int? stockFor(CartItem item) {
    if (item.product.isMissing) return 0;
    return _repository.stockForProduct(item.product.id) ?? item.product.stock;
  }

  /// Apakah kuantitas item masih boleh ditambah (produk aktif dan belum
  /// mencapai batas stok).
  bool canIncrement(CartItem item) {
    if (!item.product.isActive || item.product.isMissing) return false;
    final stock = stockFor(item);
    if (stock != null && displayQuantity(item) >= stock) return false;
    return true;
  }

  /// Apakah kuantitas item boleh diubah dengan mengetik angka secara langsung.
  bool canEditQuantity(CartItem item) {
    if (!item.product.isActive || item.product.isMissing) return false;
    final stock = stockFor(item);
    if (stock != null && stock <= 0) return false;
    return true;
  }

  void _syncBadge() {
    _repository.setOptimisticProductCount(
      _hasPendingChanges ? productCount : null,
    );
  }

  Future<bool> load() {
    _actionError = null;
    _operationError = null;
    return runTask(() async {
      await _repository.fetch();
    });
  }

  Future<bool> refresh() => load();

  void increment(CartItem item) {
    if (!canIncrement(item)) return;
    updateQuantity(item.id, displayQuantity(item) + 1);
  }

  void decrement(CartItem item) {
    if (item.product.isMissing) return;
    final currentQty = displayQuantity(item);
    if (currentQty <= 1) return;
    updateQuantity(item.id, currentQty - 1);
  }

  /// Mengubah kuantitas dari input ketikan pengguna, otomatis dibatasi
  /// minimal 1 dan maksimal sesuai stok yang diketahui.
  void setQuantity(CartItem item, int quantity) {
    if (!canEditQuantity(item)) return;
    final stock = stockFor(item);
    final clamped = stock != null ? quantity.clamp(1, stock) : quantity;
    if (clamped < 1 || clamped == displayQuantity(item)) return;
    updateQuantity(item.id, clamped);
  }

  void updateQuantity(int itemId, int quantity) {
    if (quantity < 1) return;
    final currentItem = items.where((item) => item.id == itemId).firstOrNull;
    if (currentItem != null) {
      if (currentItem.product.isMissing) return;
      final stock = stockFor(currentItem);
      if (stock != null && quantity > stock) return;
    }
    _actionError = null;
    _operationError = null;
    _pendingQuantities[itemId] = quantity;
    _syncBadge();
    notifyListeners();

    _quantityTimers[itemId]?.cancel();
    _quantityTimers[itemId] = Timer(quantityDebounce, () {
      _quantityTimers.remove(itemId);
      _commitQuantity(itemId);
    });
  }

  Future<void> _commitQuantity(int itemId) async {
    final targetQty = _pendingQuantities[itemId];
    if (targetQty == null ||
        _pendingRemovedIds.contains(itemId) ||
        _pendingClear) {
      return;
    }

    try {
      await _repository.updateItem(itemId, quantity: targetQty);
      if (_pendingQuantities[itemId] == targetQty) {
        _pendingQuantities.remove(itemId);
      }
      _syncBadge();
      notifyListeners();
    } on ApiException catch (error) {
      if (_pendingQuantities[itemId] == targetQty) {
        _pendingQuantities.remove(itemId);
      }
      _actionError = error.message;
      _syncBadge();
      notifyListeners();
    } catch (_) {
      if (_pendingQuantities[itemId] == targetQty) {
        _pendingQuantities.remove(itemId);
      }
      _actionError = 'Gagal memperbarui jumlah item. Coba lagi.';
      _syncBadge();
      notifyListeners();
    }
  }

  Future<bool> removeItem(int itemId) async {
    _quantityTimers.remove(itemId)?.cancel();
    _pendingQuantities.remove(itemId);
    _pendingRemovedIds.add(itemId);
    _actionError = null;
    _operationError = null;
    _syncBadge();
    notifyListeners();

    try {
      await _repository.removeItem(itemId);
      _pendingRemovedIds.remove(itemId);
      _syncBadge();
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _pendingRemovedIds.remove(itemId);
      _operationError = error.message;
      _syncBadge();
      notifyListeners();
      return false;
    } catch (_) {
      _pendingRemovedIds.remove(itemId);
      _operationError = 'Gagal menghapus item. Coba lagi.';
      _syncBadge();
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
    _operationError = null;
    _syncBadge();
    notifyListeners();

    try {
      await _repository.clear();
      _pendingClear = false;
      _pendingRemovedIds.clear();
      _syncBadge();
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _pendingClear = false;
      _operationError = error.message;
      _syncBadge();
      notifyListeners();
      return false;
    } catch (_) {
      _pendingClear = false;
      _operationError = 'Gagal mengosongkan keranjang. Coba lagi.';
      _syncBadge();
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    final hadPending = _hasPendingChanges;
    for (final timer in _quantityTimers.values) {
      timer.cancel();
    }
    _quantityTimers.clear();
    _repository.removeListener(notifyListeners);
    super.dispose();
    if (hadPending) {
      Future.microtask(() => _repository.setOptimisticProductCount(null));
    }
  }
}

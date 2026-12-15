import '../core/config/api_config.dart';

/// Ringkasan produk yang ada di dalam item keranjang.
class CartProduct {
  const CartProduct({
    required this.id,
    required this.name,
    this.sku = '',
    this.imageUrl,
    this.isActive = true,
    this.stock,
    this.isMissing = false,
  });

  factory CartProduct.fromJson(Map<String, dynamic> json) {
    final rawImage = json['image'] as String?;
    final rawImageUrl = json['image_url'] as String?;
    final cleanImageUrl = rawImageUrl?.trim();
    final cleanImage = rawImage?.trim();
    final rawStock = json['stock'];
    final stock = switch (rawStock) {
      int n => n,
      num n => n.toInt(),
      String s => int.tryParse(s.trim()),
      _ => null,
    };

    return CartProduct(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      sku: json['sku'] as String? ?? '',
      imageUrl: (cleanImageUrl != null && cleanImageUrl.isNotEmpty)
          ? cleanImageUrl
          : (cleanImage != null && cleanImage.isNotEmpty
                ? ApiConfig.storageUrl(cleanImage)
                : null),
      isActive: json['is_active'] as bool? ?? true,
      stock: stock,
    );
  }

  /// Placeholder ketika produk sudah dihapus di server (`product: null`).
  const CartProduct.missing()
    : id = 0,
      name = 'Produk tidak tersedia',
      sku = '',
      imageUrl = null,
      isActive = false,
      stock = 0,
      isMissing = true;

  final int id;
  final String name;
  final String sku;
  final String? imageUrl;
  final bool isActive;
  final int? stock;
  final bool isMissing;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartProduct &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          sku == other.sku &&
          imageUrl == other.imageUrl &&
          isActive == other.isActive &&
          stock == other.stock &&
          isMissing == other.isMissing;

  @override
  int get hashCode =>
      Object.hash(id, name, sku, imageUrl, isActive, stock, isMissing);
}

/// Satu baris item produk di dalam keranjang belanja.
class CartItem {
  const CartItem({
    required this.id,
    required this.product,
    required this.quantity,
    required this.price,
    required this.subtotal,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final rawProduct = json['product'];
    final CartProduct product;
    if (rawProduct == null) {
      product = const CartProduct.missing();
    } else if (rawProduct is Map<String, dynamic>) {
      product = CartProduct.fromJson(rawProduct);
    } else {
      throw const FormatException('Data produk item keranjang tidak valid.');
    }
    return CartItem(
      id: (json['id'] as num).toInt(),
      product: product,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      price: _parseDouble(json['price']),
      subtotal: _parseDouble(json['subtotal']),
    );
  }

  final int id;
  final CartProduct product;
  final int quantity;
  final double price;
  final double subtotal;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          product == other.product &&
          quantity == other.quantity &&
          price == other.price &&
          subtotal == other.subtotal;

  @override
  int get hashCode => Object.hash(id, product, quantity, price, subtotal);
}

/// Data keranjang aktif pengguna dari Mola Store API.
class Cart {
  const Cart({
    required this.id,
    this.status = 'active',
    this.totalItems = 0,
    this.totalPrice = 0,
    this.items = const [],
  });

  factory Cart.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = <CartItem>[
      if (rawItems is List)
        for (final item in rawItems)
          if (item is Map<String, dynamic>) CartItem.fromJson(item),
    ];

    return Cart(
      id: (json['id'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'active',
      totalItems: (json['total_items'] as num?)?.toInt() ?? 0,
      totalPrice: _parseDouble(json['total_price']),
      items: items,
    );
  }

  final int id;
  final String status;
  final int totalItems;
  final double totalPrice;
  final List<CartItem> items;

  /// Banyaknya jenis/baris produk yang dimasukkan ke keranjang.
  int get productCount => items.length;

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
}

double _parseDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? 0;
  return 0;
}

import '../core/config/api_config.dart';
import 'category.dart';

/// Data produk dari Mola Store API.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.sku,
    required this.price,
    required this.stock,
    this.weight = 0,
    this.description,
    this.category,
    this.image,
    this.imageUrl,
    this.isActive = true,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    final rawImage = (json['image'] as String?)?.trim();
    final image = (rawImage == null || rawImage.isEmpty) ? null : rawImage;
    final rawImageUrl = (json['image_url'] as String?)?.trim();
    final imageUrl = (rawImageUrl != null && rawImageUrl.isNotEmpty)
        ? rawImageUrl
        : (image == null ? null : ApiConfig.storageUrl(image));

    return Product(
      id: (json['id'] as num).toInt(),
      category: rawCategory is Map<String, dynamic>
          ? Category.fromJson(rawCategory)
          : null,
      name: json['name'] as String,
      slug: json['slug'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      description: json['description'] as String?,
      price: _parseDouble(json['price']),
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      weight: _parseDouble(json['weight']),
      image: image,
      imageUrl: imageUrl,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  final int id;
  final Category? category;
  final String name;
  final String slug;
  final String sku;
  final String? description;
  final double price;
  final int stock;
  final double weight;
  final String? image;
  final String? imageUrl;
  final bool isActive;

  bool get isAvailable => isActive && stock > 0;

  static double _parseDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Product &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          category == other.category &&
          name == other.name &&
          slug == other.slug &&
          sku == other.sku &&
          description == other.description &&
          price == other.price &&
          stock == other.stock &&
          weight == other.weight &&
          image == other.image &&
          imageUrl == other.imageUrl &&
          isActive == other.isActive;

  @override
  int get hashCode => Object.hash(
    id,
    category,
    name,
    slug,
    sku,
    description,
    price,
    stock,
    weight,
    image,
    imageUrl,
    isActive,
  );
}

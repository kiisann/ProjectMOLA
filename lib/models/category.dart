/// Data kategori produk dari Mola Store API.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.image,
    this.isActive = true,
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    slug: json['slug'] as String? ?? '',
    description: json['description'] as String?,
    image: json['image'] as String?,
    isActive: json['is_active'] as bool? ?? true,
  );

  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? image;
  final bool isActive;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Category &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          slug == other.slug &&
          description == other.description &&
          image == other.image &&
          isActive == other.isActive;

  @override
  int get hashCode =>
      Object.hash(id, name, slug, description, image, isActive);
}

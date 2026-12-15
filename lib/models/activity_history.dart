/// Data riwayat aktivitas dari endpoint `GET /histories`.
class ActivityHistory {
  const ActivityHistory({
    required this.id,
    required this.title,
    required this.description,
    this.activity,
    this.category,
    this.actor,
    this.createdAt,
  });

  factory ActivityHistory.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final actorFromUser = user is Map<String, dynamic> ? user['name'] : null;

    final rawTitle = _firstText([json['title']]);
    final rawActivity = _firstText([
      json['activity'],
      json['action'],
      json['event'],
      json['type'],
    ]);
    final description = _firstText([
      json['description'],
      json['message'],
      json['notes'],
      json['detail'],
    ]);

    return ActivityHistory(
      id: '${json['id'] ?? ''}',
      title: rawTitle ?? _formatActivityTitle(rawActivity) ?? 'Aktivitas',
      description: description ?? '-',
      activity: rawActivity,
      category: _firstText([json['category'], json['module'], json['model']]),
      actor: _firstText([json['user_name'], json['actor'], actorFromUser]),
      createdAt: _parseDate(json['created_at'] ?? json['createdAt']),
    );
  }

  final String id;
  final String title;
  final String description;
  final String? activity;
  final String? category;
  final String? actor;
  final DateTime? createdAt;

  static const Map<String, String> _activityLabels = {
    'cart_item_added': 'Produk Ditambahkan ke Keranjang',
    'cart_item_updated': 'Keranjang Diperbarui',
    'cart_item_removed': 'Produk Dihapus dari Keranjang',
    'cart_item_deleted': 'Produk Dihapus dari Keranjang',
    'cart_cleared': 'Keranjang Dikosongkan',
    'profile_updated': 'Profil Diperbarui',
    'avatar_updated': 'Foto Profil Diperbarui',
    'checkout_completed': 'Checkout Selesai',
    'order_created': 'Pesanan Dibuat',
    'order_paid': 'Pesanan Dibayar',
    'product_created': 'Produk Ditambahkan',
    'product_updated': 'Produk Diperbarui',
    'product_deleted': 'Produk Dihapus',
    'category_created': 'Kategori Ditambahkan',
    'category_updated': 'Kategori Diperbarui',
    'category_deleted': 'Kategori Dihapus',
  };

  static String? _formatActivityTitle(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final mapped = _activityLabels[normalized];
    if (mapped != null) return mapped;

    // Jika format kode snake_case/kebab-case dari server, ubah menjadi Title Case.
    if (!raw.contains(' ') && (raw.contains('_') || raw.contains('-'))) {
      final words = normalized
          .split(RegExp(r'[_-]+'))
          .where((word) => word.isNotEmpty)
          .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
          .toList();
      if (words.isNotEmpty) return words.join(' ');
    }
    return raw;
  }

  static String? _firstText(List<Object?> values) {
    for (final value in values) {
      if (value == null) continue;
      final text = '$value'.trim();
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  static DateTime? _parseDate(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim())?.toLocal();
    }
    return null;
  }
}

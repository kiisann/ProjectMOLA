/// Data riwayat aktivitas dari endpoint `GET /histories`.
class ActivityHistory {
  const ActivityHistory({
    required this.id,
    required this.title,
    required this.description,
    this.category,
    this.actor,
    this.createdAt,
  });

  factory ActivityHistory.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final actorFromUser = user is Map<String, dynamic> ? user['name'] : null;

    final title = _firstText([
      json['title'],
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
      title: title ?? 'Aktivitas',
      description: description ?? '-',
      category: _firstText([json['category'], json['module'], json['model']]),
      actor: _firstText([json['user_name'], json['actor'], actorFromUser]),
      createdAt: _parseDate(json['created_at'] ?? json['createdAt']),
    );
  }

  final String id;
  final String title;
  final String description;
  final String? category;
  final String? actor;
  final DateTime? createdAt;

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

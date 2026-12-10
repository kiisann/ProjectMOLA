/// Data notifikasi dari endpoint `GET /notifications`.
class AdminNotification {
  const AdminNotification({
    required this.id,
    required this.title,
    required this.message,
    this.type,
    this.isRead = false,
    this.createdAt,
  });

  factory AdminNotification.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final nested = data is Map<String, dynamic> ? data : const <String, dynamic>{};
    final rawRead = json['is_read'] ?? json['isRead'];
    final isRead = switch (rawRead) {
      bool b => b,
      num n => n != 0,
      String s => s == '1' || s.toLowerCase() == 'true',
      _ => json['read_at'] != null,
    };

    final title = _firstText([
      json['title'],
      nested['title'],
      json['type'],
    ]);
    final message = _firstText([
      json['message'],
      json['body'],
      json['description'],
      nested['message'],
      nested['body'],
    ]);

    return AdminNotification(
      id: '${json['id'] ?? ''}',
      title: title ?? 'Notifikasi',
      message: message ?? '-',
      type: _firstText([json['type'], nested['type']]),
      isRead: isRead,
      createdAt: _parseDate(json['created_at'] ?? json['createdAt']),
    );
  }

  final String id;
  final String title;
  final String message;
  final String? type;
  final bool isRead;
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

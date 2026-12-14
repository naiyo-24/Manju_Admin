class AppNotification {
  final String id;
  final String type;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final String? referenceId;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.referenceId,
  });

  AppNotification copyWith({
    String? id,
    String? type,
    String? title,
    String? message,
    bool? isRead,
    DateTime? createdAt,
    String? referenceId,
  }) {
    return AppNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      referenceId: referenceId ?? this.referenceId,
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = (json['created_at'] ?? json['createdAt'])?.toString();
    return AppNotification(
      id: json['id']?.toString() ?? '',
      type: (json['type'] ?? 'GENERAL').toString().toUpperCase(),
      title: json['title']?.toString() ?? 'Notification',
      message: json['message']?.toString() ?? '',
      isRead: (json['is_read'] ?? json['isRead']) as bool? ?? false,
      createdAt: _parseUtcToLocal(rawCreatedAt),
      referenceId: (json['reference_id'] ?? json['referenceId'])?.toString(),
    );
  }

  static DateTime _parseUtcToLocal(String? raw) {
    if (raw == null || raw.isEmpty) return DateTime.now();
    final hasTz =
        raw.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(raw);
    final normalized = hasTz ? raw : '${raw}Z';
    return (DateTime.tryParse(normalized) ?? DateTime.now()).toLocal();
  }
}

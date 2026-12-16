import 'dart:typed_data';
import '../utils/date_utils.dart';

class AdBanner {
  final String id;
  final String title;
  final String? imageUrl;
  final Uint8List? imageBytes;
  final String? imageFileName;
  final bool isActive;
  final DateTime createdAt;

  AdBanner({
    required this.id,
    this.title = '',
    this.imageUrl,
    this.imageBytes,
    this.imageFileName,
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get displayTitle =>
      title.trim().isNotEmpty ? title.trim() : 'Untitled Banner';

  AdBanner copyWith({
    String? id,
    String? title,
    String? imageUrl,
    Uint8List? imageBytes,
    String? imageFileName,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return AdBanner(
      id: id ?? this.id,
      title: title ?? this.title,
      imageUrl: imageUrl ?? this.imageUrl,
      imageBytes: imageBytes ?? this.imageBytes,
      imageFileName: imageFileName ?? this.imageFileName,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory AdBanner.fromJson(Map<String, dynamic> json) {
    return AdBanner(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      imageUrl: (json['image_url'] ?? json['imageUrl'])?.toString(),
      isActive: json['is_active'] as bool? ?? json['isActive'] as bool? ?? true,
      createdAt: parseServerTimestamp(
        (json['created_at'] ?? json['createdAt'])?.toString(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'title': title,
      'is_active': isActive,
    };
  }
}

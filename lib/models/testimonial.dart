import 'dart:typed_data';

class Testimonial {
  final String id;
  final String? tenantId;
  final String authorName;
  final String? roleOrTitle;
  final String message;
  final int rating;
  final String? imageUrl;
  final bool isActive;
  final DateTime? createdAt;
  final Uint8List? imageBytes; // Local bytes before uploading

  Testimonial({
    this.id = '',
    this.tenantId,
    required this.authorName,
    this.roleOrTitle,
    required this.message,
    this.rating = 5,
    this.imageUrl,
    this.isActive = true,
    this.createdAt,
    this.imageBytes,
  });

  Testimonial copyWith({
    String? id,
    String? tenantId,
    String? authorName,
    String? roleOrTitle,
    String? message,
    int? rating,
    String? imageUrl,
    bool? isActive,
    DateTime? createdAt,
    Uint8List? imageBytes,
  }) {
    return Testimonial(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      authorName: authorName ?? this.authorName,
      roleOrTitle: roleOrTitle ?? this.roleOrTitle,
      message: message ?? this.message,
      rating: rating ?? this.rating,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      imageBytes: imageBytes ?? this.imageBytes,
    );
  }

  factory Testimonial.fromJson(Map<String, dynamic> json) {
    return Testimonial(
      id: json['id']?.toString() ?? '',
      tenantId: json['tenant_id']?.toString(),
      authorName: json['author_name'] as String? ?? '',
      roleOrTitle: json['role_or_title'] as String?,
      message: json['message'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      imageUrl: json['image_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'author_name': authorName,
      if (roleOrTitle != null && roleOrTitle!.trim().isNotEmpty)
        'role_or_title': roleOrTitle!.trim(),
      'message': message,
      'rating': rating,
      'is_active': isActive,
      // tenant_id is set on the backend from admin_user.tenant_id
      // image_url is updated separately via /upload-image
    };
  }
}
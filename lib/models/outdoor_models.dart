import 'dart:typed_data';

enum DisplayScope {
  outdoor,
  indoor;

  String get adminBasePath =>
      this == DisplayScope.outdoor ? '/api/admin/outdoor' : '/api/admin/indoor';

  String get screenTitle =>
      this == DisplayScope.outdoor ? 'Outdoor Screen' : 'Indoor Screen';

  DisplayScope get other =>
      this == DisplayScope.outdoor ? DisplayScope.indoor : DisplayScope.outdoor;
}

List<String> _parseStringList(dynamic raw) {
  if (raw is List) {
    return raw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
  }
  return const [];
}

class OutdoorDoctor {
  final String id;
  final String name;
  final String? specialty;
  final List<String> qualifications;
  final String? experienceBadge;
  final String? scheduleDay;
  final String? scheduleTime;
  final String? address;

  final String nameEn;
  final String? specialtyEn;
  final List<String> qualificationsEn;
  final String? experienceBadgeEn;
  final String? scheduleDayEn;
  final String? scheduleTimeEn;
  final String? addressEn;

  final String? categoryId;
  final OutdoorCategory? category;
  final String? imageUrl;
  final String? diseaseImageUrl;
  final bool isActive;
  final int sortOrder;
  final DateTime? createdAt;

  // Local pending image uploads
  final Uint8List? imageBytes;
  final String? imageFileName;
  final Uint8List? diseaseImageBytes;
  final String? diseaseImageFileName;

  OutdoorDoctor({
    this.id = '',
    required this.name,
    this.specialty,
    this.qualifications = const [],
    this.experienceBadge,
    this.scheduleDay,
    this.scheduleTime,
    this.address,
    required this.nameEn,
    this.specialtyEn,
    this.qualificationsEn = const [],
    this.experienceBadgeEn,
    this.scheduleDayEn,
    this.scheduleTimeEn,
    this.addressEn,
    this.categoryId,
    this.category,
    this.imageUrl,
    this.diseaseImageUrl,
    this.isActive = true,
    this.sortOrder = 0,
    this.createdAt,
    this.imageBytes,
    this.imageFileName,
    this.diseaseImageBytes,
    this.diseaseImageFileName,
  });

  OutdoorDoctor copyWith({
    String? id,
    String? name,
    String? specialty,
    List<String>? qualifications,
    String? experienceBadge,
    String? scheduleDay,
    String? scheduleTime,
    String? address,
    String? nameEn,
    String? specialtyEn,
    List<String>? qualificationsEn,
    String? experienceBadgeEn,
    String? scheduleDayEn,
    String? scheduleTimeEn,
    String? addressEn,
    String? categoryId,
    OutdoorCategory? category,
    String? imageUrl,
    String? diseaseImageUrl,
    bool? isActive,
    int? sortOrder,
    DateTime? createdAt,
    Uint8List? imageBytes,
    String? imageFileName,
    Uint8List? diseaseImageBytes,
    String? diseaseImageFileName,
  }) {
    return OutdoorDoctor(
      id: id ?? this.id,
      name: name ?? this.name,
      specialty: specialty ?? this.specialty,
      qualifications: qualifications ?? this.qualifications,
      experienceBadge: experienceBadge ?? this.experienceBadge,
      scheduleDay: scheduleDay ?? this.scheduleDay,
      scheduleTime: scheduleTime ?? this.scheduleTime,
      address: address ?? this.address,
      nameEn: nameEn ?? this.nameEn,
      specialtyEn: specialtyEn ?? this.specialtyEn,
      qualificationsEn: qualificationsEn ?? this.qualificationsEn,
      experienceBadgeEn: experienceBadgeEn ?? this.experienceBadgeEn,
      scheduleDayEn: scheduleDayEn ?? this.scheduleDayEn,
      scheduleTimeEn: scheduleTimeEn ?? this.scheduleTimeEn,
      addressEn: addressEn ?? this.addressEn,
      categoryId: categoryId ?? this.categoryId,
      category: category ?? this.category,
      imageUrl: imageUrl ?? this.imageUrl,
      diseaseImageUrl: diseaseImageUrl ?? this.diseaseImageUrl,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      imageBytes: imageBytes ?? this.imageBytes,
      imageFileName: imageFileName ?? this.imageFileName,
      diseaseImageBytes: diseaseImageBytes ?? this.diseaseImageBytes,
      diseaseImageFileName: diseaseImageFileName ?? this.diseaseImageFileName,
    );
  }

  factory OutdoorDoctor.fromJson(Map<String, dynamic> json) {
    final createdRaw = (json['createdAt'] ?? json['created_at']) as String?;
    final rawCategory = json['category'];
    final parsedCategory = rawCategory is Map<String, dynamic>
        ? OutdoorCategory.fromJson(rawCategory)
        : null;

    return OutdoorDoctor(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      specialty: json['specialty'] as String?,
      qualifications: _parseStringList(json['qualifications']),
      experienceBadge:
          (json['experienceBadge'] ?? json['experience_badge']) as String?,
      scheduleDay: (json['scheduleDay'] ?? json['schedule_day']) as String?,
      scheduleTime: (json['scheduleTime'] ?? json['schedule_time']) as String?,
      address: json['address'] as String?,
      nameEn: (json['nameEn'] ?? json['name_en']) as String? ?? '',
      specialtyEn: (json['specialtyEn'] ?? json['specialty_en']) as String?,
      qualificationsEn: _parseStringList(
        json['qualificationsEn'] ?? json['qualifications_en'],
      ),
      experienceBadgeEn: (json['experienceBadgeEn'] ??
          json['experience_badge_en']) as String?,
      scheduleDayEn:
          (json['scheduleDayEn'] ?? json['schedule_day_en']) as String?,
      scheduleTimeEn:
          (json['scheduleTimeEn'] ?? json['schedule_time_en']) as String?,
      addressEn: (json['addressEn'] ?? json['address_en']) as String?,
      categoryId: (json['categoryId'] ?? json['category_id'])?.toString() ??
          parsedCategory?.id,
      category: parsedCategory,
      imageUrl: (json['imageUrl'] ?? json['image_url']) as String?,
      diseaseImageUrl:
          (json['diseaseImageUrl'] ?? json['disease_image_url']) as String?,
      isActive: (json['isActive'] ?? json['is_active']) as bool? ?? true,
      sortOrder:
          ((json['sortOrder'] ?? json['sort_order']) as num?)?.toInt() ?? 0,
      createdAt: createdRaw != null ? DateTime.tryParse(createdRaw) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'qualifications': qualifications,
      'experience_badge': experienceBadge,
      'schedule_day': scheduleDay,
      'schedule_time': scheduleTime,
      'address': address,
      'name_en': nameEn,
      'qualifications_en': qualificationsEn,
      'experience_badge_en': experienceBadgeEn,
      'schedule_day_en': scheduleDayEn,
      'schedule_time_en': scheduleTimeEn,
      'address_en': addressEn,
      'categoryId': categoryId,
      'is_active': isActive,
      'sort_order': sortOrder,
      if (imageUrl != null) 'image_url': imageUrl,
      if (diseaseImageUrl != null) 'disease_image_url': diseaseImageUrl,
    };
  }
}

class OutdoorLabTest {
  final String id;
  final String name;
  final String? description;
  final String nameEn;
  final String? descriptionEn;
  final String? imageUrl;
  final String? videoUrl;
  final bool isActive;
  final int sortOrder;
  final DateTime? createdAt;

  // Local pending media upload (image or video)
  final Uint8List? mediaBytes;
  final String? mediaFileName;

  OutdoorLabTest({
    this.id = '',
    required this.name,
    this.description,
    required this.nameEn,
    this.descriptionEn,
    this.imageUrl,
    this.videoUrl,
    this.isActive = true,
    this.sortOrder = 0,
    this.createdAt,
    this.mediaBytes,
    this.mediaFileName,
  });

  OutdoorLabTest copyWith({
    String? id,
    String? name,
    String? description,
    String? nameEn,
    String? descriptionEn,
    String? imageUrl,
    String? videoUrl,
    bool? isActive,
    int? sortOrder,
    DateTime? createdAt,
    Uint8List? mediaBytes,
    String? mediaFileName,
  }) {
    return OutdoorLabTest(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      nameEn: nameEn ?? this.nameEn,
      descriptionEn: descriptionEn ?? this.descriptionEn,
      imageUrl: imageUrl ?? this.imageUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      mediaBytes: mediaBytes ?? this.mediaBytes,
      mediaFileName: mediaFileName ?? this.mediaFileName,
    );
  }

  factory OutdoorLabTest.fromJson(Map<String, dynamic> json) {
    final createdRaw = (json['createdAt'] ?? json['created_at']) as String?;
    return OutdoorLabTest(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      nameEn: (json['nameEn'] ?? json['name_en']) as String? ?? '',
      descriptionEn:
          (json['descriptionEn'] ?? json['description_en']) as String?,
      imageUrl: (json['imageUrl'] ?? json['image_url']) as String?,
      videoUrl: (json['videoUrl'] ?? json['video_url']) as String?,
      isActive: (json['isActive'] ?? json['is_active']) as bool? ?? true,
      sortOrder:
          ((json['sortOrder'] ?? json['sort_order']) as num?)?.toInt() ?? 0,
      createdAt: createdRaw != null ? DateTime.tryParse(createdRaw) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'name_en': nameEn,
      'description_en': descriptionEn,
      'is_active': isActive,
      'sort_order': sortOrder,
      if (imageUrl != null) 'image_url': imageUrl,
      if (videoUrl != null) 'video_url': videoUrl,
    };
  }
}

class OutdoorCategory {
  final String id;
  final String title;
  final String? titleEn;
  final String? imageUrl;
  final String? videoUrl;
  final bool isActive;
  final int sortOrder;
  final DateTime? createdAt;

  // Local pending media upload (image or video)
  final Uint8List? mediaBytes;
  final String? mediaFileName;

  OutdoorCategory({
    this.id = '',
    required this.title,
    this.titleEn,
    this.imageUrl,
    this.videoUrl,
    this.isActive = true,
    this.sortOrder = 0,
    this.createdAt,
    this.mediaBytes,
    this.mediaFileName,
  });

  OutdoorCategory copyWith({
    String? id,
    String? title,
    String? titleEn,
    String? imageUrl,
    String? videoUrl,
    bool? isActive,
    int? sortOrder,
    DateTime? createdAt,
    Uint8List? mediaBytes,
    String? mediaFileName,
  }) {
    return OutdoorCategory(
      id: id ?? this.id,
      title: title ?? this.title,
      titleEn: titleEn ?? this.titleEn,
      imageUrl: imageUrl ?? this.imageUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      mediaBytes: mediaBytes ?? this.mediaBytes,
      mediaFileName: mediaFileName ?? this.mediaFileName,
    );
  }

  factory OutdoorCategory.fromJson(Map<String, dynamic> json) {
    final createdRaw = (json['createdAt'] ?? json['created_at']) as String?;
    return OutdoorCategory(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      titleEn: (json['titleEn'] ?? json['title_en']) as String?,
      imageUrl: (json['imageUrl'] ?? json['image_url']) as String?,
      videoUrl: (json['videoUrl'] ?? json['video_url']) as String?,
      isActive: (json['isActive'] ?? json['is_active']) as bool? ?? true,
      sortOrder:
          ((json['sortOrder'] ?? json['sort_order']) as num?)?.toInt() ?? 0,
      createdAt: createdRaw != null ? DateTime.tryParse(createdRaw) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'title_en': titleEn,
      'is_active': isActive,
      'sort_order': sortOrder,
      if (imageUrl != null) 'image_url': imageUrl,
      if (videoUrl != null) 'video_url': videoUrl,
    };
  }
}

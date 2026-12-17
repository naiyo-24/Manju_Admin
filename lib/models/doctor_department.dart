import 'package:flutter/material.dart';
import '../utils/date_utils.dart';

/// Represents a medical department/specialty registered by the admin,
/// with an icon and title for both the Admin Panel and Mobile App.
class DoctorDepartment {
  final String id;
  final String? tenantId;
  final String name;
  final String key;
  final String iconKey;
  final bool isActive;
  final int sortOrder;
  final DateTime createdAt;

  DoctorDepartment({
    required this.id,
    this.tenantId,
    required this.name,
    required this.key,
    required this.iconKey,
    this.isActive = true,
    this.sortOrder = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  IconData get icon => iconForKey(iconKey);

  static String normalizeKey(String name) {
    final upper = name
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return upper.isEmpty ? 'GENERAL_PHYSICIAN' : upper;
  }

  DoctorDepartment copyWith({
    String? id,
    String? tenantId,
    String? name,
    String? key,
    String? iconKey,
    bool? isActive,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return DoctorDepartment(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      name: name ?? this.name,
      key: key ?? this.key,
      iconKey: iconKey ?? this.iconKey,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory DoctorDepartment.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? json['title'] ?? '').toString();
    final rawKey = (json['key'] ?? json['specialty_key'] ?? '').toString();
    return DoctorDepartment(
      id: json['id']?.toString() ?? '',
      tenantId: (json['tenant_id'] ?? json['tenantId'])?.toString(),
      name: name,
      key: rawKey.isNotEmpty ? rawKey : normalizeKey(name),
      iconKey: (json['icon_key'] ?? json['iconKey'] ?? json['icon'] ?? 'medical_services')
          .toString(),
      isActive: json['is_active'] as bool? ?? json['isActive'] as bool? ?? true,
      sortOrder: (json['sort_order'] ?? json['sortOrder'] as num?)?.toInt() ?? 0,
      createdAt: parseServerTimestamp(
        (json['created_at'] ?? json['createdAt'])?.toString(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      'key': key,
      'icon_key': iconKey,
      'is_active': isActive,
      'sort_order': sortOrder,
    };
  }

  /// Curated medical/clinic icon options for the Icon Selection Dropdown.
  static const List<({String key, String label, IconData icon})> iconOptions = [
    (key: 'medical_services', label: 'General Medicine (Stethoscope)', icon: Icons.medical_services_outlined),
    (key: 'favorite', label: 'Cardiology (Heart)', icon: Icons.favorite_outline),
    (key: 'monitor_heart', label: 'Cardiac Care / ICU (ECG)', icon: Icons.monitor_heart_outlined),
    (key: 'psychology', label: 'Neurology / Psychiatry (Brain)', icon: Icons.psychology_outlined),
    (key: 'face', label: 'Dermatology (Skin & Face)', icon: Icons.face_retouching_natural),
    (key: 'pregnant_woman', label: 'Gynecology & Obstetrics', icon: Icons.pregnant_woman),
    (key: 'child_care', label: 'Pediatrics (Child Care)', icon: Icons.child_care),
    (key: 'visibility', label: 'Ophthalmology (Eye Care)', icon: Icons.visibility_outlined),
    (key: 'hearing', label: 'ENT (Ear, Nose & Throat)', icon: Icons.hearing),
    (key: 'accessibility_new', label: 'Orthopedics (Bones & Joints)', icon: Icons.accessibility_new),
    (key: 'elderly', label: 'Geriatrics (Senior Care)', icon: Icons.elderly),
    (key: 'healing', label: 'General Surgery / Wound Care', icon: Icons.healing),
    (key: 'biotech', label: 'Pathology / Microbiology', icon: Icons.biotech),
    (key: 'science', label: 'Lab Diagnostics / Research', icon: Icons.science_outlined),
    (key: 'medication', label: 'Internal Medicine / Pharmacy', icon: Icons.medication_outlined),
    (key: 'vaccines', label: 'Immunization / Vaccination', icon: Icons.vaccines_outlined),
    (key: 'bloodtype', label: 'Hematology / Blood Bank', icon: Icons.bloodtype_outlined),
    (key: 'air', label: 'Pulmonology (Lungs & Respiratory)', icon: Icons.air),
    (key: 'water_drop', label: 'Nephrology / Urology', icon: Icons.water_drop_outlined),
    (key: 'restaurant', label: 'Gastroenterology / Nutrition', icon: Icons.restaurant_outlined),
    (key: 'fitness_center', label: 'Sports Medicine / Rehab', icon: Icons.fitness_center),
    (key: 'directions_walk', label: 'Physiotherapy / Mobility', icon: Icons.directions_walk),
    (key: 'local_hospital', label: 'Emergency / Trauma Care', icon: Icons.local_hospital_outlined),
    (key: 'emergency', label: 'Critical / Urgent Care', icon: Icons.emergency_outlined),
    (key: 'health_and_safety', label: 'Preventive / Family Medicine', icon: Icons.health_and_safety_outlined),
    (key: 'volunteer_activism', label: 'Oncology / Palliative Care', icon: Icons.volunteer_activism_outlined),
    (key: 'thermostat', label: 'Fever & Infectious Diseases', icon: Icons.thermostat_outlined),
    (key: 'bedtime', label: 'Sleep Medicine', icon: Icons.bedtime_outlined),
    (key: 'video_call', label: 'Telemedicine / Online Consult', icon: Icons.video_call_outlined),
    (key: 'spa', label: 'Wellness / Ayurveda', icon: Icons.spa_outlined),
  ];

  static IconData iconForKey(String iconKey) {
    for (final opt in iconOptions) {
      if (opt.key == iconKey) return opt.icon;
    }
    return Icons.medical_services_outlined;
  }

  static String labelForIconKey(String iconKey) {
    for (final opt in iconOptions) {
      if (opt.key == iconKey) return opt.label;
    }
    return 'General Medicine';
  }
}

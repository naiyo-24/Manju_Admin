import 'package:flutter/material.dart';
import '../utils/date_utils.dart';

/// Represents a medical department/specialty registered by the admin,
/// with an icon and title for both the Admin Panel and Mobile App.
class DoctorDepartment {
  final String id;
  final String name;
  final String key;
  final String iconKey;
  final DateTime createdAt;

  DoctorDepartment({
    required this.id,
    required this.name,
    required this.key,
    required this.iconKey,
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
    String? name,
    String? key,
    String? iconKey,
    DateTime? createdAt,
  }) {
    return DoctorDepartment(
      id: id ?? this.id,
      name: name ?? this.name,
      key: key ?? this.key,
      iconKey: iconKey ?? this.iconKey,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory DoctorDepartment.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? json['title'] ?? '').toString();
    final rawKey = (json['key'] ?? json['specialty_key'] ?? '').toString();
    return DoctorDepartment(
      id: json['id']?.toString() ?? '',
      name: name,
      key: rawKey.isNotEmpty ? rawKey : normalizeKey(name),
      iconKey: (json['icon_key'] ?? json['iconKey'] ?? json['icon'] ?? 'medical_services')
          .toString(),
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
    };
  }

  /// Curated medical/clinic icon options for the Icon Selection Dropdown.
  static const List<({String key, String label, IconData icon})> iconOptions = [
    (key: 'medical_services', label: 'General Medicine (Stethoscope)', icon: Icons.medical_services_outlined),
    (key: 'favorite', label: 'Cardiology (Heart)', icon: Icons.favorite_outline),
    (key: 'monitor_heart', label: 'Cardiac Care (ECG)', icon: Icons.monitor_heart_outlined),
    (key: 'psychology', label: 'Neurology / Mental Health (Brain)', icon: Icons.psychology_outlined),
    (key: 'face', label: 'Dermatology (Skin & Face)', icon: Icons.face_retouching_natural),
    (key: 'pregnant_woman', label: 'Gynecology (Women\'s Health)', icon: Icons.pregnant_woman),
    (key: 'child_care', label: 'Pediatrics (Child Care)', icon: Icons.child_care),
    (key: 'visibility', label: 'Ophthalmology (Eye Care)', icon: Icons.visibility_outlined),
    (key: 'hearing', label: 'ENT (Ear, Nose & Throat)', icon: Icons.hearing),
    (key: 'accessibility_new', label: 'Orthopedics (Bones & Joints)', icon: Icons.accessibility_new),
    (key: 'elderly', label: 'Geriatrics (Senior Care)', icon: Icons.elderly),
    (key: 'healing', label: 'Surgery / Wound Care', icon: Icons.healing),
    (key: 'biotech', label: 'Pathology / Diagnostics', icon: Icons.biotech),
    (key: 'medication', label: 'Internal Medicine / Pharmacy', icon: Icons.medication_outlined),
    (key: 'local_hospital', label: 'Emergency / General Clinic', icon: Icons.local_hospital_outlined),
    (key: 'spa', label: 'Wellness / Physiotherapy', icon: Icons.spa_outlined),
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

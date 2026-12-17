import 'dart:typed_data';
import 'doctor_department.dart';

class Doctor {
  static const Map<String, String> specialtyLabels = {
    'GENERAL_PHYSICIAN': 'General Physician',
    'DERMATOLOGIST': 'Dermatologist (Skin)',
    'CARDIOLOGIST': 'Cardiologist (Heart)',
    'GYNECOLOGIST': "Gynecologist (Women's Health)",
    'PEDIATRICIAN': 'Pediatrician (Child Specialist)',
    'NEUROLOGIST': 'Neurologist (Brain & Nerves)',
  };

  static String formatSpecialty(String key) {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return 'General Physician';
    return specialtyLabels[trimmed.toUpperCase()] ?? trimmed;
  }

  String get displaySpecialty =>
      (department != null && department!.name.trim().isNotEmpty)
          ? department!.name.trim()
          : formatSpecialty(specialtyKey);

  final String id;
  final String name;
  final String specialtyKey;
  final String? departmentId;
  final DoctorDepartment? department;
  final String qualification;
  final List<String> hospitals;
  final List<String> availableAt;
  final String? chamberLocation;
  final bool isInChamber;
  final String experience;
  final double fee;
  final String about;
  final Uint8List? profilePicture;
  final String? imageUrl;

  Doctor({
    required this.id,
    required this.name,
    required this.specialtyKey,
    this.departmentId,
    this.department,
    this.qualification = '',
    this.hospitals = const [],
    this.availableAt = const [],
    this.chamberLocation,
    this.isInChamber = false,
    this.experience = '',
    required this.fee,
    this.about = '',
    this.profilePicture,
    this.imageUrl,
  });

  Doctor copyWith({
    String? id,
    String? name,
    String? specialtyKey,
    String? departmentId,
    DoctorDepartment? department,
    String? qualification,
    List<String>? hospitals,
    List<String>? availableAt,
    String? chamberLocation,
    bool clearChamberLocation = false,
    bool? isInChamber,
    String? experience,
    double? fee,
    String? about,
    Uint8List? profilePicture,
    String? imageUrl,
  }) {
    return Doctor(
      id: id ?? this.id,
      name: name ?? this.name,
      specialtyKey: specialtyKey ?? this.specialtyKey,
      departmentId: departmentId ?? this.departmentId,
      department: department ?? this.department,
      qualification: qualification ?? this.qualification,
      hospitals: hospitals ?? this.hospitals,
      availableAt: availableAt ?? this.availableAt,
      chamberLocation: clearChamberLocation
          ? null
          : (chamberLocation ?? this.chamberLocation),
      isInChamber: isInChamber ?? this.isInChamber,
      experience: experience ?? this.experience,
      fee: fee ?? this.fee,
      about: about ?? this.about,
      profilePicture: profilePicture ?? this.profilePicture,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  factory Doctor.fromJson(Map<String, dynamic> json) {
    final rawHospitals = json['hospitals'];
    final List<String> parsedHospitals;
    if (rawHospitals is List) {
      parsedHospitals = rawHospitals
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (rawHospitals is String && rawHospitals.trim().isNotEmpty) {
      parsedHospitals = rawHospitals
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else {
      parsedHospitals = const [];
    }

    final rawAvailableAt = json['available_at'] ?? json['availableAt'];
    final List<String> parsedAvailableAt;
    if (rawAvailableAt is List) {
      parsedAvailableAt = rawAvailableAt
          .map((e) => e.toString().trim().toUpperCase())
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (rawAvailableAt is String && rawAvailableAt.trim().isNotEmpty) {
      parsedAvailableAt = rawAvailableAt
          .split(',')
          .map((e) => e.trim().toUpperCase())
          .where((e) => e.isNotEmpty)
          .toList();
    } else {
      parsedAvailableAt = const [];
    }

    final rawDept = json['department'];
    final parsedDept = rawDept is Map
        ? DoctorDepartment.fromJson(Map<String, dynamic>.from(rawDept))
        : null;
    final rawChamber =
        (json['chamber_location'] ?? json['chamberLocation'])?.toString().trim();

    return Doctor(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      specialtyKey: (json['specialty_key'] ?? json['specialtyKey'])?.toString() ?? '',
      departmentId:
          (json['department_id'] ?? json['departmentId'])?.toString(),
      department: parsedDept,
      qualification: json['qualification']?.toString() ?? '',
      hospitals: parsedHospitals,
      availableAt: parsedAvailableAt,
      chamberLocation: (rawChamber != null && rawChamber.isNotEmpty)
          ? rawChamber.toUpperCase()
          : null,
      isInChamber: json['is_in_chamber'] as bool? ??
          json['isInChamber'] as bool? ??
          (rawChamber != null && rawChamber.isNotEmpty),
      experience: json['experience']?.toString() ?? '',
      fee: (json['fee'] as num?)?.toDouble() ?? 0.0,
      about: json['about']?.toString() ?? '',
      imageUrl: (json['image_url'] ?? json['imageUrl'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      'specialty_key': specialtyKey, // Backend expects snake_case
      if (departmentId != null && departmentId!.isNotEmpty)
        'department_id': departmentId,
      'qualification': qualification.trim().isEmpty ? null : qualification.trim(),
      'hospitals': hospitals,
      'available_at': availableAt,
      'experience': experience,
      'fee': fee,
      'about': about,
      // We don't send imageUrl in JSON, it's updated via a separate file upload endpoint
    };
  }
}

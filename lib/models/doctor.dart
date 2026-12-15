import 'dart:typed_data';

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

  String get displaySpecialty => formatSpecialty(specialtyKey);

  final String id;
  final String name;
  final String specialtyKey;
  final String qualification;
  final List<String> hospitals;
  final String experience;
  final double fee;
  final String about;
  final Uint8List? profilePicture;
  final String? imageUrl;

  Doctor({
    required this.id,
    required this.name,
    required this.specialtyKey,
    this.qualification = '',
    this.hospitals = const [],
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
    String? qualification,
    List<String>? hospitals,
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
      qualification: qualification ?? this.qualification,
      hospitals: hospitals ?? this.hospitals,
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

    return Doctor(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      specialtyKey: (json['specialty_key'] ?? json['specialtyKey'])?.toString() ?? '',
      qualification: json['qualification']?.toString() ?? '',
      hospitals: parsedHospitals,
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
      'qualification': qualification.trim().isEmpty ? null : qualification.trim(),
      'hospitals': hospitals,
      'experience': experience,
      'fee': fee,
      'about': about,
      // We don't send imageUrl in JSON, it's updated via a separate file upload endpoint
    };
  }
}

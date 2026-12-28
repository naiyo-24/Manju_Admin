import 'dart:typed_data';
import '../utils/date_utils.dart';

class Appointment {
  final String id;
  final String userId;
  final String? userPhone;
  final String doctorId;
  final String status; // "pending", "confirmed", "COMPLETED"
  final DateTime preferredDate;
  final Map<String, dynamic>? formDetails;
  final String? adminNotes;
  
  // Local state for file upload testing
  final Uint8List? prescriptionBytes;
  final String? prescriptionFileName;
  
  // URL from backend (simulated)
  final String? prescriptionUrl;
  final DateTime createdAt;

  Appointment({
    required this.id,
    required this.userId,
    this.userPhone,
    required this.doctorId,
    this.status = 'pending',
    required this.preferredDate,
    this.formDetails,
    this.adminNotes,
    this.prescriptionBytes,
    this.prescriptionFileName,
    this.prescriptionUrl,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String? get displayNote {
    if (adminNotes != null && adminNotes!.trim().isNotEmpty) {
      return adminNotes!.trim();
    }
    final formNotes = formDetails?['notes']?.toString().trim();
    if (formNotes != null && formNotes.isNotEmpty) {
      return formNotes;
    }
    return null;
  }

  String? get displayPhone {
    if (userPhone != null && userPhone!.trim().isNotEmpty) {
      return userPhone!.trim();
    }
    final fromForm =
        formDetails?['phone'] ?? formDetails?['patient_phone'];
    if (fromForm != null && fromForm.toString().trim().isNotEmpty) {
      return fromForm.toString().trim();
    }
    return null;
  }

  Appointment copyWith({
    String? id,
    String? userId,
    String? userPhone,
    String? doctorId,
    String? status,
    DateTime? preferredDate,
    Map<String, dynamic>? formDetails,
    String? adminNotes,
    Uint8List? prescriptionBytes,
    String? prescriptionFileName,
    String? prescriptionUrl,
    DateTime? createdAt,
  }) {
    return Appointment(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userPhone: userPhone ?? this.userPhone,
      doctorId: doctorId ?? this.doctorId,
      status: status ?? this.status,
      preferredDate: preferredDate ?? this.preferredDate,
      formDetails: formDetails ?? this.formDetails,
      adminNotes: adminNotes ?? this.adminNotes,
      prescriptionBytes: prescriptionBytes ?? this.prescriptionBytes,
      prescriptionFileName: prescriptionFileName ?? this.prescriptionFileName,
      prescriptionUrl: prescriptionUrl ?? this.prescriptionUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory Appointment.fromJson(Map<String, dynamic> json) {
    final userObj = json['user'];
    final parsedUserPhone = (json['userPhone'] ??
            json['user_phone'] ??
            json['phone'] ??
            (userObj is Map ? userObj['phone'] : null))
        ?.toString();
    final parsedFormDetails =
        json['formDetails'] as Map<String, dynamic>? ??
            json['form_details'] as Map<String, dynamic>?;
    final parsedAdminNotes = (json['adminNotes'] ??
            json['admin_notes'] ??
            parsedFormDetails?['admin_notes'])
        ?.toString();

    return Appointment(
      id: json['id'] as String,
      userId: json['userId'] as String? ?? json['user_id'] as String? ?? '',
      userPhone: parsedUserPhone,
      doctorId: (json['doctor'] != null && json['doctor']['id'] != null)
          ? json['doctor']['id'] as String
          : json['doctorId'] as String? ?? json['doctor_id'] as String? ?? '',
      status: json['status'] as String? ?? 'PENDING_CONFIRMATION',
      preferredDate: json['preferredDate'] != null 
          ? DateTime.parse(json['preferredDate']) 
          : (json['preferred_date'] != null ? DateTime.parse(json['preferred_date']) : DateTime.now()),
      formDetails: parsedFormDetails,
      adminNotes: parsedAdminNotes,
      prescriptionUrl: json['prescriptionUrl'] as String? ?? json['prescription_url'] as String?,
      createdAt: parseServerTimestamp(
        (json['createdAt'] ?? json['created_at'])?.toString(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'user_id': userId,
      'doctor_id': doctorId,
      'status': status,
      'preferred_date': preferredDate.toIso8601String().split('T')[0],
      if (formDetails != null) 'form_details': formDetails,
      if (adminNotes != null) 'admin_notes': adminNotes,
      // prescriptionUrl is handled via separate upload API
    };
  }
}

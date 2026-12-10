/// Represents a medicine order managed by admins.
class MedicineOrder {
  static const Map<String, String> statusLabels = {
    'PENDING_CONFIRMATION': 'Pending Confirmation',
    'CONFIRMED': 'Confirmed',
    'AGENT_ASSIGNED': 'Agent Assigned',
    'OUT_FOR_DELIVERY': 'Out for Delivery',
    'DELIVERED': 'Delivered',
    'CANCELLED': 'Cancelled',
  };

  static const List<String> allStatuses = [
    'PENDING_CONFIRMATION',
    'CONFIRMED',
    'AGENT_ASSIGNED',
    'OUT_FOR_DELIVERY',
    'DELIVERED',
    'CANCELLED',
  ];

  static String formatStatus(String status) {
    return statusLabels[status.toUpperCase()] ?? status.replaceAll('_', ' ');
  }

  final String id;
  final String? userId;
  final String? adminId;
  final String? acceptedByName;
  final String phone;
  final String? patientName;
  final String? age;
  final String? gender;
  final String? deliveryAddress;
  final String? notes;
  final String? adminNotes;
  final double? totalAmount;
  final String status;
  final String? prescriptionUrl;
  final DateTime createdAt;

  const MedicineOrder({
    required this.id,
    this.userId,
    this.adminId,
    this.acceptedByName,
    required this.phone,
    this.patientName,
    this.age,
    this.gender,
    this.deliveryAddress,
    this.notes,
    this.adminNotes,
    this.totalAmount,
    required this.status,
    this.prescriptionUrl,
    required this.createdAt,
  });

  String get displayPatientName =>
      (patientName != null && patientName!.trim().isNotEmpty)
          ? patientName!.trim()
          : 'N/A';

  MedicineOrder copyWith({
    String? id,
    String? userId,
    String? adminId,
    String? acceptedByName,
    String? phone,
    String? patientName,
    String? age,
    String? gender,
    String? deliveryAddress,
    String? notes,
    String? adminNotes,
    double? totalAmount,
    String? status,
    String? prescriptionUrl,
    DateTime? createdAt,
  }) {
    return MedicineOrder(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      adminId: adminId ?? this.adminId,
      acceptedByName: acceptedByName ?? this.acceptedByName,
      phone: phone ?? this.phone,
      patientName: patientName ?? this.patientName,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      notes: notes ?? this.notes,
      adminNotes: adminNotes ?? this.adminNotes,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      prescriptionUrl: prescriptionUrl ?? this.prescriptionUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory MedicineOrder.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = (json['createdAt'] ?? json['created_at'])?.toString();
    final rawTotal = json['totalAmount'] ?? json['total_amount'];

    return MedicineOrder(
      id: json['id']?.toString() ?? '',
      userId: (json['userId'] ?? json['user_id'])?.toString(),
      adminId: (json['adminId'] ?? json['admin_id'])?.toString(),
      acceptedByName:
          (json['acceptedByName'] ?? json['accepted_by_name'])?.toString(),
      phone: json['phone']?.toString() ?? '',
      patientName: (json['patientName'] ?? json['patient_name'])?.toString(),
      age: json['age']?.toString(),
      gender: json['gender']?.toString(),
      deliveryAddress:
          (json['deliveryAddress'] ?? json['delivery_address'])?.toString(),
      notes: json['notes']?.toString(),
      adminNotes: (json['adminNotes'] ?? json['admin_notes'])?.toString(),
      totalAmount: rawTotal is num
          ? rawTotal.toDouble()
          : double.tryParse(rawTotal?.toString() ?? ''),
      status: json['status']?.toString() ?? 'PENDING_CONFIRMATION',
      prescriptionUrl:
          (json['prescriptionUrl'] ?? json['prescription_url'])?.toString(),
      createdAt: _parseUtcToLocal(rawCreatedAt),
    );
  }

  static DateTime _parseUtcToLocal(String? raw) {
    if (raw == null || raw.isEmpty) return DateTime.now();
    final hasTz = raw.endsWith('Z') ||
        RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(raw);
    final normalized = hasTz ? raw : '${raw}Z';
    return (DateTime.tryParse(normalized) ?? DateTime.now()).toLocal();
  }
}

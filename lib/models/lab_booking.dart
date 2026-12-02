import 'dart:typed_data';

class LabBooking {
  final String id;
  final String userId;
  final String paymentMethod;
  final List<Map<String, dynamic>> bookedItems;
  final String status;
  final double totalAmount;
  final DateTime preferredDate;
  final Map<String, dynamic>? formDetails;
  final String? reportUrl;
  final Uint8List? reportBytes;
  final String? reportFileName;
  final DateTime createdAt;

  LabBooking({
    required this.id,
    required this.userId,
    this.paymentMethod = 'COD',
    required this.bookedItems,
    required this.status,
    required this.totalAmount,
    required this.preferredDate,
    this.formDetails,
    this.reportUrl,
    this.reportBytes,
    this.reportFileName,
    required this.createdAt,
  });

  LabBooking copyWith({
    String? id,
    String? userId,
    String? paymentMethod,
    List<Map<String, dynamic>>? bookedItems,
    String? status,
    double? totalAmount,
    DateTime? preferredDate,
    Map<String, dynamic>? formDetails,
    String? reportUrl,
    Uint8List? reportBytes,
    String? reportFileName,
    DateTime? createdAt,
  }) {
    return LabBooking(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      bookedItems: bookedItems ?? this.bookedItems,
      status: status ?? this.status,
      totalAmount: totalAmount ?? this.totalAmount,
      preferredDate: preferredDate ?? this.preferredDate,
      formDetails: formDetails ?? this.formDetails,
      reportUrl: reportUrl ?? this.reportUrl,
      reportBytes: reportBytes ?? this.reportBytes,
      reportFileName: reportFileName ?? this.reportFileName,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory LabBooking.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['bookedItems'] ?? json['booked_items']) as List<dynamic>?;
    final rawFormDetails = json['formDetails'] ?? json['form_details'];
    final rawPreferredDate = (json['preferredDate'] ?? json['preferred_date']) as String?;
    final rawCreatedAt = (json['createdAt'] ?? json['created_at']) as String?;

    return LabBooking(
      id: json['id']?.toString() ?? '',
      userId: (json['userId'] ?? json['user_id'])?.toString() ?? '',
      paymentMethod: (json['paymentMethod'] ?? json['payment_method']) as String? ?? 'COD',
      bookedItems: rawItems
              ?.map((item) => Map<String, dynamic>.from(item as Map))
              .toList() ??
          [],
      status: json['status'] as String? ?? 'PENDING_CONFIRMATION',
      totalAmount: ((json['totalAmount'] ?? json['total_amount']) as num?)?.toDouble() ?? 0.0,
      preferredDate: rawPreferredDate != null
          ? DateTime.parse(rawPreferredDate)
          : DateTime.now(),
      formDetails: rawFormDetails != null
          ? Map<String, dynamic>.from(rawFormDetails as Map)
          : null,
      reportUrl: (json['reportUrl'] ?? json['report_url']) as String?,
      createdAt: rawCreatedAt != null
          ? DateTime.parse(rawCreatedAt)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'payment_method': paymentMethod,
      'status': status,
      'preferred_date': preferredDate.toIso8601String().split('T')[0],
      if (formDetails != null) 'form_details': formDetails,
      if (bookedItems.isNotEmpty) 'item_ids': bookedItems.map((i) => i['id']).toList(),
    };
  }
}

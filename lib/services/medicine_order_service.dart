import 'dart:typed_data';
import 'package:dio/dio.dart';

import '../models/medicine_order.dart';
import 'api_client.dart';

class MedicineOrderService {
  Dio get _dio => ApiClient().dio;

  /// Lists medicine orders via
  /// `GET /api/admin/medicine-orders?status=<status>&limit=<limit>&offset=<offset>`.
  Future<List<MedicineOrder>> getMedicineOrders({
    String? query,
    String? status,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/api/admin/medicine-orders',
        queryParameters: {
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          if (status != null && status.isNotEmpty) 'status': status,
          'limit': limit,
          'offset': offset,
        },
      );

      return _parseOrdersResponse(response.data);
    } catch (e) {
      throw Exception(_mapError(e));
    }
  }

  /// Counts total and unclaimed medicine orders across pages (`limit <= 200`).
  Future<({int total, int unclaimed})> getOrderCounts() async {
    int total = 0;
    int unclaimed = 0;
    int offset = 0;
    const batchSize = 200;

    while (true) {
      final batch = await getMedicineOrders(limit: batchSize, offset: offset);
      total += batch.length;
      unclaimed +=
          batch.where((o) => o.adminId == null || o.adminId!.isEmpty).length;
      if (batch.length < batchSize) break;
      offset += batchSize;
    }

    return (total: total, unclaimed: unclaimed);
  }

  /// Searches medicine orders on the server by patient name or phone via
  /// `GET /api/admin/medicine-orders/search?q=<query>&status=<status>&limit=<limit>&offset=<offset>`.
  Future<List<MedicineOrder>> searchMedicineOrders(
    String query, {
    String? status,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/api/admin/medicine-orders/search',
        queryParameters: {
          'q': query.trim(),
          if (status != null && status.isNotEmpty) 'status': status,
          'limit': limit,
          'offset': offset,
        },
      );

      return _parseOrdersResponse(response.data);
    } catch (e) {
      throw Exception(_mapError(e));
    }
  }

  List<MedicineOrder> _parseOrdersResponse(dynamic raw) {
    final List<dynamic> list = raw is List
        ? raw
        : (raw is Map<String, dynamic>
            ? (raw['items'] ?? raw['orders'] ?? raw['data'] ?? const [])
                as List<dynamic>
            : const []);

    return list
        .map((e) => MedicineOrder.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Claims an unclaimed medicine order for the current admin via
  /// `POST /api/admin/medicine-orders/{id}/accept`.
  Future<MedicineOrder> acceptOrder(String id) async {
    try {
      final response = await _dio.post('/api/admin/medicine-orders/$id/accept');
      return MedicineOrder.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_mapError(e));
    }
  }

  /// Updates an accepted medicine order via `PATCH /api/admin/medicine-orders/{id}`.
  Future<MedicineOrder> updateOrder(
    String id,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _dio.patch(
        '/api/admin/medicine-orders/$id',
        data: payload,
      );
      return MedicineOrder.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_mapError(e));
    }
  }

  /// Deletes an accepted medicine order via `DELETE /api/admin/medicine-orders/{id}`.
  Future<void> deleteOrder(String id) async {
    try {
      await _dio.delete('/api/admin/medicine-orders/$id');
    } catch (e) {
      throw Exception(_mapError(e));
    }
  }

  /// Creates a medicine order via `POST /api/admin/medicine-orders` (`multipart/form-data`).
  Future<MedicineOrder> createOrder({
    required Uint8List fileBytes,
    required String fileName,
    required String phone,
    String? userId,
    String? patientName,
    String? age,
    String? gender,
    String? deliveryAddress,
    String? notes,
    String? adminNotes,
    double? totalAmount,
    String? status,
  }) async {
    try {
      final formMap = <String, dynamic>{
        'file': MultipartFile.fromBytes(
          fileBytes,
          filename: fileName.isEmpty ? 'prescription.jpg' : fileName,
        ),
        'phone': phone.trim(),
        if (userId != null && userId.trim().isNotEmpty)
          'user_id': userId.trim(),
        if (patientName != null && patientName.trim().isNotEmpty)
          'patient_name': patientName.trim(),
        if (age != null && age.trim().isNotEmpty) 'age': age.trim(),
        if (gender != null && gender.trim().isNotEmpty) 'gender': gender.trim(),
        if (deliveryAddress != null && deliveryAddress.trim().isNotEmpty)
          'delivery_address': deliveryAddress.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (adminNotes != null && adminNotes.trim().isNotEmpty)
          'admin_notes': adminNotes.trim(),
        'total_amount': ?totalAmount,
        if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      };

      final response = await _dio.post(
        '/api/admin/medicine-orders',
        data: FormData.fromMap(formMap),
      );
      return MedicineOrder.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_mapError(e));
    }
  }

  /// Searches customers by phone/name via `GET /api/users?search=...` for
  /// optional `user_id` selection when creating a medicine order.
  Future<List<Map<String, dynamic>>> searchCustomers(String query) async {
    try {
      final response = await _dio.get(
        '/api/users',
        queryParameters: {'search': query.trim()},
      );
      final raw = response.data;
      final List<dynamic> list = raw is List
          ? raw
          : (raw is Map<String, dynamic>
              ? (raw['items'] ??
                      raw['users'] ??
                      raw['data'] ??
                      raw['results'] ??
                      const []) as List<dynamic>
              : const []);
      return list.whereType<Map<String, dynamic>>().toList();
    } catch (e) {
      throw Exception(_mapError(e));
    }
  }

  /// Fetches the prescription bytes using the authenticated Dio client from
  /// `GET /api/medicine-orders/{id}/prescription`, preserving the original extension.
  Future<({Uint8List bytes, String fileName})> downloadPrescription(
    String id, {
    String? fallbackUrl,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        '/api/medicine-orders/$id/prescription',
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw Exception('Received empty prescription file.');
      }

      final fileName = _resolveDownloadFileName(
        contentDisposition: response.headers.value('content-disposition'),
        contentType: response.headers.value('content-type'),
        fallbackUrl: fallbackUrl,
        orderId: id,
      );

      return (bytes: Uint8List.fromList(data), fileName: fileName);
    } catch (e) {
      throw Exception(_mapError(e));
    }
  }

  String _resolveDownloadFileName({
    String? contentDisposition,
    String? contentType,
    String? fallbackUrl,
    required String orderId,
  }) {
    if (contentDisposition != null) {
      final match = RegExp(
        r'''filename\*?=(?:UTF-8'')?"?([^";\r\n]+)"?''',
        caseSensitive: false,
      ).firstMatch(contentDisposition);
      final headerName = match?.group(1)?.trim();
      if (headerName != null && headerName.contains('.')) {
        return headerName;
      }
    }

    if (fallbackUrl != null && fallbackUrl.trim().isNotEmpty) {
      final uri = Uri.tryParse(fallbackUrl.trim());
      if (uri != null &&
          uri.pathSegments.isNotEmpty &&
          uri.pathSegments.last.contains('.')) {
        return uri.pathSegments.last;
      }
    }

    final mime = (contentType ?? '').toLowerCase();
    if (mime.contains('image/png')) return 'prescription_$orderId.png';
    if (mime.contains('image/jpeg') || mime.contains('image/jpg')) {
      return 'prescription_$orderId.jpg';
    }
    if (mime.contains('image/webp')) return 'prescription_$orderId.webp';
    if (mime.contains('application/pdf')) return 'prescription_$orderId.pdf';
    return 'prescription_$orderId';
  }

  String _mapError(dynamic error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final data = error.response?.data;
      final detail = data is Map<String, dynamic>
          ? (data['detail'] ?? data['message'])?.toString()
          : null;

      if (status == 409) {
        return detail ?? 'This order has already been accepted by another admin.';
      }
      if (status == 401 || status == 403) {
        return detail ?? 'Unauthorized or locked by another admin.';
      }
      if (detail != null && detail.isNotEmpty) {
        return detail;
      }
    }
    return ApiClient().handleError(error);
  }
}

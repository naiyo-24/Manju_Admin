import 'package:dio/dio.dart';
import 'dart:typed_data';
import '../models/lab_booking.dart';
import 'api_client.dart';

class LabBookingService {
  Dio get _dio => ApiClient().dio;

  Future<List<LabBooking>> getLabBookings({String? status}) async {
    const String query = '''
      query GetAdminLabBookings(\$status: String) {
        getAdminLabBookings(status: \$status) {
          id
          userId
          paymentMethod
          bookedItems
          status
          totalAmount
          preferredDate
          formDetails
          adminNotes
          reportUrl
          createdAt
        }
      }
    ''';

    try {
      final response = await _dio.post(
        '/graphql',
        data: {
          'query': query,
          if (status != null) 'variables': {'status': status},
        },
      );

      if (response.data['errors'] != null) {
        throw Exception(response.data['errors'][0]['message']);
      }

      final data = response.data['data']['getAdminLabBookings'] as List;
      return data.map((json) => LabBooking.fromJson(json as Map<String, dynamic>)).toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  /// Searches booked lab tests on the server by patient name (or query)
  /// via the dedicated admin search endpoint `GET /api/admin/lab-bookings/search`.
  Future<List<LabBooking>> searchLabBookings(
    String query, {
    String? status,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/api/admin/lab-bookings/search',
        queryParameters: {
          'q': query.trim(),
          if (status != null && status.isNotEmpty) 'status': status,
          'limit': limit,
          'offset': offset,
        },
      );

      // Support either a raw JSON list or `{ "items": [...] }` envelope.
      final raw = response.data;
      final List<dynamic> list = raw is List
          ? raw
          : (raw is Map<String, dynamic> && raw['items'] is List
              ? raw['items'] as List<dynamic>
              : const []);

      return list
          .map((json) => LabBooking.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<LabBooking> createLabBooking(LabBooking booking) async {
    try {
      final response = await _dio.post(
        '/api/lab-bookings',
        data: {
          'user_id': booking.userId,
          'item_ids': booking.bookedItems.map((i) => i['id']).toList(),
          'preferred_date': booking.preferredDate.toIso8601String().split('T')[0],
          if (booking.formDetails != null) 'form_details': booking.formDetails,
          if (booking.adminNotes != null && booking.adminNotes!.trim().isNotEmpty)
            'admin_notes': booking.adminNotes!.trim(),
          'payment_method': booking.paymentMethod,
          'status': booking.status,
        },
      );
      
      return LabBooking.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> updateLabBookingStatus(String id, String newStatus) async {
    try {
      await _dio.patch(
        '/api/admin/lab-bookings/$id',
        data: {
          'status': newStatus,
        },
      );
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<LabBooking> updateLabBookingDetails(LabBooking booking) async {
    try {
      final response = await _dio.patch(
        '/api/admin/lab-bookings/${booking.id}',
        data: {
          'status': booking.status,
          'preferred_date': booking.preferredDate.toIso8601String().split('T')[0],
          'item_ids': booking.bookedItems.map((i) => i['id']).toList(),
          if (booking.formDetails != null) 'form_details': booking.formDetails,
          if (booking.adminNotes != null) 'admin_notes': booking.adminNotes,
        },
      );
      if (response.data is Map<String, dynamic>) {
        return LabBooking.fromJson(response.data as Map<String, dynamic>);
      }
      return booking;
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> cancelLabBooking(String id) async {
    await updateLabBookingStatus(id, 'CANCELLED');
  }

  Future<void> deleteLabBooking(String id) async {
    try {
      await _dio.delete('/api/admin/lab-bookings/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }
  
  Future<String> uploadLabReport(String id, Uint8List fileBytes, String fileName) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(fileBytes, filename: fileName),
      });

      final response = await _dio.post(
        '/api/admin/lab-bookings/$id/upload-report',
        data: formData,
      );

      return response.data['report_url'] as String;
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

    Future<String> createGuestUser(String name, String phone) async {
    final trimmedPhone = phone.trim();
    try {
      // 1. Search for an existing customer by phone
      final searchResponse = await _dio.get(
        '/api/users',
        queryParameters: {'search': trimmedPhone},
      );

            final dynamic rawData = searchResponse.data;
      final List<dynamic> users = rawData is List
          ? rawData
          : rawData is Map<String, dynamic>
              ? (rawData['items'] ??
                      rawData['users'] ??
                      rawData['data'] ??
                      rawData['results'] ??
                      const []) as List<dynamic>
              : const [];

      final inputDigits = trimmedPhone.replaceAll(RegExp(r'\D'), '');

      for (final item in users) {
        if (item is Map<String, dynamic> && item['id'] != null) {
          final itemPhone = item['phone']?.toString().trim() ?? '';
          final itemDigits = itemPhone.replaceAll(RegExp(r'\D'), '');

          final isExactMatch = itemPhone == trimmedPhone;
          final isTenDigitMatch = inputDigits.length >= 10 &&
              itemDigits.length >= 10 &&
              itemDigits.endsWith(
                inputDigits.substring(inputDigits.length - 10),
              );

          if (isExactMatch || isTenDigitMatch) {
            return item['id'].toString();
          }
        }
      }

      // 2. No existing customer found — create a new one
      final response = await _dio.post(
        '/api/users/create',
        data: {
          'role': 'USER',
          'name': name.isEmpty ? 'Walk-in Patient' : name,
          'phone': trimmedPhone,
        },
      );
      return response.data['id'] as String;
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }
}

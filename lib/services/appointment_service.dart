import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../models/appointment.dart';
import 'api_client.dart';

class AppointmentService {
  GraphQLClient get _graphQLClient => ApiClient().graphQLClient;
  Dio get _dio => ApiClient().dio;
  static final Map<String, String> _userPhoneCache = {};

  /// Resolves a user's phone number from [userId] with an in-memory cache.
  Future<String?> getUserPhoneById(String userId) async {
    final trimmedId = userId.trim();
    if (trimmedId.isEmpty) return null;
    if (_userPhoneCache.containsKey(trimmedId)) {
      return _userPhoneCache[trimmedId];
    }

    try {
      final response = await _dio.get('/api/users/$trimmedId');
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final phone = data['phone']?.toString().trim();
        if (phone != null && phone.isNotEmpty) {
          _userPhoneCache[trimmedId] = phone;
          return phone;
        }
      }
    } catch (_) {
      // Fallback to listing users if GET /api/users/{id} is unavailable.
    }

    try {
      final listResponse = await _dio.get('/api/users');
      final dynamic rawData = listResponse.data;
      final List<dynamic> users = rawData is List
          ? rawData
          : rawData is Map<String, dynamic>
              ? (rawData['items'] ??
                      rawData['users'] ??
                      rawData['data'] ??
                      rawData['results'] ??
                      const []) as List<dynamic>
              : const [];

      for (final item in users) {
        if (item is Map<String, dynamic> &&
            item['id']?.toString() == trimmedId) {
          final phone = item['phone']?.toString().trim();
          if (phone != null && phone.isNotEmpty) {
            _userPhoneCache[trimmedId] = phone;
            return phone;
          }
        }
      }
    } catch (_) {}

    return null;
  }

  static const String _getAdminAppointmentsQuery = '''
    query GetAdminAppointments(\$status: String) {
      getAdminAppointments(status: \$status) {
        id
        userId
        doctorId
        status
        preferredDate
        formDetails
        adminNotes
        prescriptionUrl
        createdAt
      }
    }
  ''';

  Future<List<Appointment>> getAppointments({String? status}) async {
    final QueryOptions options = QueryOptions(
      document: gql(_getAdminAppointmentsQuery),
      variables: status != null ? {'status': status} : {},
      fetchPolicy: FetchPolicy.noCache,
    );

    final QueryResult result = await _graphQLClient.query(options);

    if (result.hasException) {
      throw Exception(ApiClient().handleError(result.exception));
    }

    final List<dynamic>? data = result.data?['getAdminAppointments'];
    if (data == null) return [];

    return data.map((json) => Appointment.fromJson(json as Map<String, dynamic>)).toList();
  }

  /// Searches booked appointments on the server by patient name (or query)
  /// via the dedicated admin search endpoint `GET /api/admin/appointments/search`.
  Future<List<Appointment>> searchAppointments(
    String query, {
    String? doctorId,
    String? status,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/api/admin/appointments/search',
        queryParameters: {
          'q': query.trim(),
          if (doctorId != null && doctorId.isNotEmpty) 'doctor_id': doctorId,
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
          .map((json) => Appointment.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Appointment> createAppointment(Appointment appointment) async {
    try {
      final response = await _dio.post(
        '/api/appointments',
        data: {
          'user_id': appointment.userId,
          'doctor_id': appointment.doctorId,
          'preferred_date': appointment.preferredDate.toIso8601String().split('T')[0],
          if (appointment.formDetails != null) 'form_details': appointment.formDetails,
          if (appointment.adminNotes != null && appointment.adminNotes!.trim().isNotEmpty)
            'admin_notes': appointment.adminNotes!.trim(),
          'status': appointment.status,
        },
      );
      
      return Appointment.fromJson(response.data as Map<String, dynamic>);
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

  Future<void> updateAppointmentStatus(String id, String newStatus) async {
    try {
      await _dio.patch(
        '/api/admin/appointments/$id',
        data: {'status': newStatus},
      );
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Appointment> updateAppointmentDetails(Appointment appt) async {
    try {
      final response = await _dio.patch(
        '/api/admin/appointments/${appt.id}',
        data: {
          'status': appt.status,
          'doctor_id': appt.doctorId,
          'preferred_date': appt.preferredDate.toIso8601String().split('T')[0],
          if (appt.formDetails != null) 'form_details': appt.formDetails,
          if (appt.adminNotes != null) 'admin_notes': appt.adminNotes,
        },
      );
      if (response.data is Map<String, dynamic>) {
        return Appointment.fromJson(response.data as Map<String, dynamic>);
      }
      return appt;
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteAppointment(String id) async {
    try {
      await _dio.delete('/api/admin/appointments/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  /// Uploads a prescription file (`.pdf`, `.jpg`, `.jpeg`, `.png`, `.webp`)
  /// via `POST /api/admin/appointments/{id}/upload-prescription` and returns the
  /// updated [Appointment] (`prescriptionUrl` set, `status` updated to `COMPLETED`).
  Future<Appointment> uploadPrescription(
    String id,
    Uint8List fileBytes,
    String fileName,
  ) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          fileBytes,
          filename: fileName.isEmpty ? 'prescription.pdf' : fileName,
        ),
      });

      final response = await _dio.post(
        '/api/admin/appointments/$id/upload-prescription',
        data: formData,
      );

      return Appointment.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_mapPrescriptionError(e));
    }
  }

  /// Downloads the prescription file bytes using the authenticated Dio client
  /// (`Authorization: Bearer <token>`) from
  /// `GET /api/appointments/{id}/download-prescription`, preserving the
  /// original file extension from `Content-Disposition`, `Content-Type`, or [fallbackUrl].
  Future<({Uint8List bytes, String fileName})> downloadPrescriptionPdf(
    String id, {
    String? fallbackUrl,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        '/api/appointments/$id/download-prescription',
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
      );

      return (bytes: Uint8List.fromList(data), fileName: fileName);
    } catch (e) {
      throw Exception(_mapPrescriptionError(e));
    }
  }

  String _resolveDownloadFileName({
    String? contentDisposition,
    String? contentType,
    String? fallbackUrl,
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
    if (mime.contains('image/png')) return 'Prescription.png';
    if (mime.contains('image/jpeg') || mime.contains('image/jpg')) {
      return 'Prescription.jpg';
    }
    if (mime.contains('image/webp')) return 'Prescription.webp';
    return 'Prescription.pdf';
  }

  /// Downloads the actual uploaded prescription file from [prescriptionUrl]
  /// (e.g. `/uploads/prescriptions/app_<id>.pdf`).
  Future<Uint8List> downloadUploadedPrescription(String prescriptionUrl) async {
    try {
      final response = await _dio.get<List<int>>(
        prescriptionUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw Exception('Uploaded prescription file is empty.');
      }
      return Uint8List.fromList(data);
    } catch (e) {
      throw Exception(_mapPrescriptionError(e));
    }
  }

  String _mapPrescriptionError(dynamic error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final data = error.response?.data;
      final serverDetail = data is Map<String, dynamic>
          ? (data['detail'] ?? data['message'])?.toString()
          : null;

      if (status == 400) {
        return serverDetail ??
            'Invalid file format. Allowed: PDF, JPG, JPEG, PNG, WEBP.';
      }
      if (status == 401 || status == 403) {
        return 'Session expired or unauthorized. Please log in again.';
      }
      if (serverDetail != null && serverDetail.isNotEmpty) {
        return serverDetail;
      }
    }
    return ApiClient().handleError(error);
  }
}

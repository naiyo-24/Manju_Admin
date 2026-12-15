import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/outdoor_models.dart';
import 'api_client.dart';

class OutdoorService {
  Dio get _dio => ApiClient().dio;

  /// Downloads existing media bytes from a relative `/uploads/...` or full URL
  /// so assets can be copied across Indoor and Outdoor screens.
  Future<(Uint8List bytes, String fileName)?> downloadMediaBytes(
    String? url,
  ) async {
    if (url == null || url.trim().isEmpty) return null;
    try {
      final response = await _dio.get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null || data.isEmpty) return null;
      final uri = Uri.tryParse(url);
      final segment = uri?.pathSegments.isNotEmpty == true
          ? uri!.pathSegments.last
          : 'media.jpg';
      final fileName = segment.contains('.') ? segment : '$segment.jpg';
      return (Uint8List.fromList(data), fileName);
    } catch (_) {
      return null;
    }
  }

  // -------------------------------------------------------------------------
  // Doctors (/api/admin/outdoor/doctors | /api/admin/indoor/doctors)
  // -------------------------------------------------------------------------

  Future<List<OutdoorDoctor>> getDoctors(DisplayScope scope) async {
    try {
      final response = await _dio.get('${scope.adminBasePath}/doctors');
      final list = response.data as List<dynamic>;
      return list
          .map((e) => OutdoorDoctor.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorDoctor> createDoctor(
    DisplayScope scope,
    OutdoorDoctor doctor,
  ) async {
    try {
      final response = await _dio.post(
        '${scope.adminBasePath}/doctors',
        data: doctor.toJson(),
      );
      return OutdoorDoctor.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorDoctor> updateDoctor(
    DisplayScope scope,
    OutdoorDoctor doctor,
  ) async {
    try {
      final response = await _dio.put(
        '${scope.adminBasePath}/doctors/${doctor.id}',
        data: doctor.toJson(),
      );
      return OutdoorDoctor.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteDoctor(DisplayScope scope, String id) async {
    try {
      await _dio.delete('${scope.adminBasePath}/doctors/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<String> uploadDoctorImage(
    DisplayScope scope,
    String doctorId,
    Uint8List bytes, {
    required String field, // 'imageUrl' or 'diseaseImageUrl'
    String fileName = 'image.jpg',
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      });
      final response = await _dio.post(
        '${scope.adminBasePath}/doctors/$doctorId/upload-image',
        queryParameters: {'field': field},
        data: formData,
      );
      return response.data['url'] as String;
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  // -------------------------------------------------------------------------
  // Lab Tests (/api/admin/outdoor/lab-tests | /api/admin/indoor/lab-tests)
  // -------------------------------------------------------------------------

  Future<List<OutdoorLabTest>> getLabTests(DisplayScope scope) async {
    try {
      final response = await _dio.get('${scope.adminBasePath}/lab-tests');
      final list = response.data as List<dynamic>;
      return list
          .map((e) => OutdoorLabTest.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  /// Searches outdoor/indoor lab tests on the server via
  /// `GET /api/admin/outdoor/lab-tests/search` or `GET /api/admin/indoor/lab-tests/search`.
  Future<List<OutdoorLabTest>> searchLabTests(
    DisplayScope scope,
    String query, {
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '${scope.adminBasePath}/lab-tests/search',
        queryParameters: {
          'q': query.trim(),
          'limit': limit,
          'offset': offset,
        },
      );

      final raw = response.data;
      final List<dynamic> list = raw is List
          ? raw
          : (raw is Map<String, dynamic> && raw['items'] is List
              ? raw['items'] as List<dynamic>
              : const []);

      return list
          .map((e) => OutdoorLabTest.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorLabTest> createLabTest(
    DisplayScope scope,
    OutdoorLabTest test,
  ) async {
    try {
      final response = await _dio.post(
        '${scope.adminBasePath}/lab-tests',
        data: test.toJson(),
      );
      return OutdoorLabTest.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorLabTest> updateLabTest(
    DisplayScope scope,
    OutdoorLabTest test,
  ) async {
    try {
      final response = await _dio.put(
        '${scope.adminBasePath}/lab-tests/${test.id}',
        data: test.toJson(),
      );
      return OutdoorLabTest.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteLabTest(DisplayScope scope, String id) async {
    try {
      await _dio.delete('${scope.adminBasePath}/lab-tests/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Map<String, dynamic>> uploadLabTestMedia(
    DisplayScope scope,
    String testId,
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      });
      final response = await _dio.post(
        '${scope.adminBasePath}/lab-tests/$testId/upload-media',
        data: formData,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  // -------------------------------------------------------------------------
  // Categories (/api/admin/outdoor/categories | /api/admin/indoor/categories)
  // -------------------------------------------------------------------------

  Future<List<OutdoorCategory>> getCategories(DisplayScope scope) async {
    try {
      final response = await _dio.get('${scope.adminBasePath}/categories');
      final list = response.data as List<dynamic>;
      return list
          .map((e) => OutdoorCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorCategory> createCategory(
    DisplayScope scope,
    OutdoorCategory category,
  ) async {
    try {
      final response = await _dio.post(
        '${scope.adminBasePath}/categories',
        data: category.toJson(),
      );
      return OutdoorCategory.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorCategory> updateCategory(
    DisplayScope scope,
    OutdoorCategory category,
  ) async {
    try {
      final response = await _dio.put(
        '${scope.adminBasePath}/categories/${category.id}',
        data: category.toJson(),
      );
      return OutdoorCategory.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteCategory(DisplayScope scope, String id) async {
    try {
      await _dio.delete('${scope.adminBasePath}/categories/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Map<String, dynamic>> uploadCategoryMedia(
    DisplayScope scope,
    String categoryId,
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      });
      final response = await _dio.post(
        '${scope.adminBasePath}/categories/$categoryId/upload-media',
        data: formData,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }
}

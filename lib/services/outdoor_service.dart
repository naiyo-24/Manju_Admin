import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/outdoor_models.dart';
import 'api_client.dart';

class OutdoorService {
  Dio get _dio => ApiClient().dio;

  // -------------------------------------------------------------------------
  // Outdoor Doctors
  // -------------------------------------------------------------------------

  Future<List<OutdoorDoctor>> getDoctors({bool? isWaiting}) async {
    try {
      final response = await _dio.get(
        '/api/admin/outdoor/doctors',
        queryParameters: {
          'is_waiting': ?isWaiting,
        },
      );
      final list = response.data as List<dynamic>;
      return list
          .map((e) => OutdoorDoctor.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorDoctor> createDoctor(OutdoorDoctor doctor) async {
    try {
      final response = await _dio.post(
        '/api/admin/outdoor/doctors',
        data: doctor.toJson(),
      );
      return OutdoorDoctor.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorDoctor> updateDoctor(OutdoorDoctor doctor) async {
    try {
      final response = await _dio.put(
        '/api/admin/outdoor/doctors/${doctor.id}',
        data: doctor.toJson(),
      );
      return OutdoorDoctor.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteDoctor(String id) async {
    try {
      await _dio.delete('/api/admin/outdoor/doctors/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<String> uploadDoctorImage(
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
        '/api/admin/outdoor/doctors/$doctorId/upload-image',
        queryParameters: {'field': field},
        data: formData,
      );
      return response.data['url'] as String;
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  // -------------------------------------------------------------------------
  // Outdoor Lab Tests
  // -------------------------------------------------------------------------

  Future<List<OutdoorLabTest>> getLabTests({bool? isWaiting}) async {
    try {
      final response = await _dio.get(
        '/api/admin/outdoor/lab-tests',
        queryParameters: {
          'is_waiting': ?isWaiting,
        },
      );
      final list = response.data as List<dynamic>;
      return list
          .map((e) => OutdoorLabTest.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorLabTest> createLabTest(OutdoorLabTest test) async {
    try {
      final response = await _dio.post(
        '/api/admin/outdoor/lab-tests',
        data: test.toJson(),
      );
      return OutdoorLabTest.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorLabTest> updateLabTest(OutdoorLabTest test) async {
    try {
      final response = await _dio.put(
        '/api/admin/outdoor/lab-tests/${test.id}',
        data: test.toJson(),
      );
      return OutdoorLabTest.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteLabTest(String id) async {
    try {
      await _dio.delete('/api/admin/outdoor/lab-tests/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Map<String, dynamic>> uploadLabTestMedia(
    String testId,
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      });
      final response = await _dio.post(
        '/api/admin/outdoor/lab-tests/$testId/upload-media',
        data: formData,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  // -------------------------------------------------------------------------
  // Outdoor Categories / Departments
  // -------------------------------------------------------------------------

  Future<List<OutdoorCategory>> getCategories({bool? isWaiting}) async {
    try {
      final response = await _dio.get(
        '/api/admin/outdoor/categories',
        queryParameters: {
          'is_waiting': ?isWaiting,
        },
      );
      final list = response.data as List<dynamic>;
      return list
          .map((e) => OutdoorCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorCategory> createCategory(OutdoorCategory category) async {
    try {
      final response = await _dio.post(
        '/api/admin/outdoor/categories',
        data: category.toJson(),
      );
      return OutdoorCategory.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<OutdoorCategory> updateCategory(OutdoorCategory category) async {
    try {
      final response = await _dio.put(
        '/api/admin/outdoor/categories/${category.id}',
        data: category.toJson(),
      );
      return OutdoorCategory.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteCategory(String id) async {
    try {
      await _dio.delete('/api/admin/outdoor/categories/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Map<String, dynamic>> uploadCategoryMedia(
    String categoryId,
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      });
      final response = await _dio.post(
        '/api/admin/outdoor/categories/$categoryId/upload-media',
        data: formData,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }
}

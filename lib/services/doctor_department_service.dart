import 'package:dio/dio.dart';

import '../models/doctor_department.dart';
import 'api_client.dart';

class DoctorDepartmentService {
  Dio get _dio => ApiClient().dio;

  /// Lists all departments (active & inactive) via `GET /api/admin/departments`.
  Future<List<DoctorDepartment>> getDepartments() async {
    try {
      final response = await _dio.get('/api/admin/departments');
      final raw = response.data;
      final List<dynamic> list = raw is List
          ? raw
          : (raw is Map<String, dynamic> && raw['items'] is List
              ? raw['items'] as List<dynamic>
              : const []);
      return list
          .map(
            (e) => DoctorDepartment.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  /// Creates a department via `POST /api/admin/departments`.
  Future<DoctorDepartment> createDepartment({
    required String name,
    String? key,
    required String iconKey,
    bool isActive = true,
    int sortOrder = 0,
  }) async {
    try {
      final response = await _dio.post(
        '/api/admin/departments',
        data: {
          'name': name.trim(),
          if (key != null && key.trim().isNotEmpty) 'key': key.trim(),
          'icon_key': iconKey,
          'is_active': isActive,
          'sort_order': sortOrder,
        },
      );
      return DoctorDepartment.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  /// Updates a department via `PATCH /api/admin/departments/{department_id}`.
  Future<DoctorDepartment> updateDepartment(
    String id, {
    String? name,
    String? key,
    String? iconKey,
    bool? isActive,
    int? sortOrder,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (name != null) 'name': name.trim(),
        if (key != null && key.trim().isNotEmpty) 'key': key.trim(),
        if (iconKey != null) 'icon_key': iconKey,
        if (isActive != null) 'is_active': isActive,
        if (sortOrder != null) 'sort_order': sortOrder,
      };
      final response = await _dio.patch(
        '/api/admin/departments/$id',
        data: payload,
      );
      return DoctorDepartment.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  /// Deletes a department via `DELETE /api/admin/departments/{department_id}`.
  Future<void> deleteDepartment(String id) async {
    try {
      await _dio.delete('/api/admin/departments/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }
}

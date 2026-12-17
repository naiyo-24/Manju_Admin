import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../models/doctor.dart';
import 'api_client.dart';

class DoctorService {
  GraphQLClient get _graphQLClient => ApiClient().graphQLClient;
  Dio get _dio => ApiClient().dio;

  // GraphQL Queries
  static const String _getDoctorsQuery = '''
    query GetDoctors(\$limit: Int, \$skip: Int) {
      getDoctors(limit: \$limit, skip: \$skip) {
        id
        name
        specialtyKey
        experience
        fee
        about
        imageUrl
        qualification
        hospitals
        chamberLocation
        isInChamber
        availableAt
        departmentId
        department {
          id
          name
          key
          iconKey
        }
      }
    }
  ''';

  static const String _getDoctorsLegacyQuery = '''
    query GetDoctors(\$limit: Int, \$skip: Int) {
      getDoctors(limit: \$limit, skip: \$skip) {
        id
        name
        specialtyKey
        experience
        fee
        about
        imageUrl
      }
    }
  ''';

  Future<List<Doctor>> getDoctors({int limit = 20, int skip = 0}) async {
    QueryResult result = await _graphQLClient.query(
      QueryOptions(
        document: gql(_getDoctorsQuery),
        variables: {'limit': limit, 'skip': skip},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );

    if (result.hasException) {
      final errStr = result.exception.toString();
      if (errStr.contains('Cannot query field') &&
          (errStr.contains('qualification') ||
              errStr.contains('hospitals') ||
              errStr.contains('availableAt') ||
              errStr.contains('chamberLocation') ||
              errStr.contains('isInChamber') ||
              errStr.contains('department'))) {
        debugPrint(
          'Backend DoctorType missing newer fields; falling back to legacy GetDoctors query.',
        );
        result = await _graphQLClient.query(
          QueryOptions(
            document: gql(_getDoctorsLegacyQuery),
            variables: {'limit': limit, 'skip': skip},
            fetchPolicy: FetchPolicy.noCache,
          ),
        );
      }
    }

    if (result.hasException) {
      debugPrint('GetDoctors GraphQL error: ${result.exception}');
      throw Exception(ApiClient().handleError(result.exception));
    }

    final List<dynamic>? doctorsData = result.data?['getDoctors'];
    if (doctorsData == null) return [];

    return doctorsData.map((json) => Doctor.fromJson(json as Map<String, dynamic>)).toList();
  }

  static const String _getDoctorIdsQuery = '''
    query GetDoctorIds {
      getDoctors(limit: 10000, skip: 0) {
        id
      }
    }
  ''';

  Future<int> getDoctorCount() async {
    final result = await _graphQLClient.query(
      QueryOptions(
        document: gql(_getDoctorIdsQuery),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    if (result.hasException) {
      throw Exception(ApiClient().handleError(result.exception));
    }
    final list = result.data?['getDoctors'] as List<dynamic>? ?? const [];
    return list.length;
  }

  Future<Doctor> createDoctor(Doctor doctor) async {
    try {
      final response = await _dio.post(
        '/api/admin/doctors/',
        data: doctor.toJson(),
      );
      
      return Doctor.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Doctor> updateDoctor(Doctor doctor) async {
    try {
      final response = await _dio.patch(
        '/api/admin/doctors/${doctor.id}',
        data: doctor.toJson(),
      );
      if (response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        final parsed = Doctor.fromJson(data);
        return parsed.copyWith(
          qualification: data.containsKey('qualification')
              ? parsed.qualification
              : doctor.qualification,
          hospitals:
              data.containsKey('hospitals') ? parsed.hospitals : doctor.hospitals,
          availableAt: (data.containsKey('available_at') ||
                  data.containsKey('availableAt'))
              ? parsed.availableAt
              : doctor.availableAt,
          departmentId: (data.containsKey('department_id') ||
                  data.containsKey('departmentId'))
              ? parsed.departmentId
              : doctor.departmentId,
          department: data.containsKey('department')
              ? parsed.department
              : doctor.department,
        );
      }
      return doctor;
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  /// Updates a doctor's live chamber status (`"BERABERI"`, `"RATANPUR"`, or `null`)
  /// via `PATCH /api/admin/doctors/{doctor_id}/chamber`.
  Future<Doctor> updateDoctorChamber(
    String doctorId,
    String? chamberLocation,
  ) async {
    try {
      final response = await _dio.patch(
        '/api/admin/doctors/$doctorId/chamber',
        data: {'chamber_location': chamberLocation},
      );
      return Doctor.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteDoctor(String id) async {
    try {
      await _dio.delete('/api/admin/doctors/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Doctor> uploadDoctorImage(String id, Uint8List imageBytes) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          imageBytes,
          filename: 'profile.jpg', // A default filename is required by most backends
        ),
      });

      final response = await _dio.post(
        '/api/admin/doctors/$id/upload-image',
        data: formData,
      );

      return Doctor.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }
}



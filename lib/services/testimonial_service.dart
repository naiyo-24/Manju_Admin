import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/testimonial.dart';
import 'api_client.dart';

class TestimonialService {
  final Dio _dio = ApiClient().dio;

  Future<List<Testimonial>> getTestimonials({
    int skip = 0,
    int limit = 100,
  }) async {
    try {
      final response = await _dio.get(
        '/api/admin/testimonials/',
        queryParameters: {'skip': skip, 'limit': limit},
      );

      final List<dynamic> data = response.data as List<dynamic>;
      return data
          .map((json) => Testimonial.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Testimonial> createTestimonial(Testimonial testimonial) async {
    try {
      final response = await _dio.post(
        '/api/admin/testimonials/',
        data: testimonial.toJson(),
      );

      return Testimonial.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Testimonial> updateTestimonial(
    String id,
    Map<String, dynamic> updates,
  ) async {
    try {
      final response = await _dio.patch(
        '/api/admin/testimonials/$id',
        data: updates,
      );

      return Testimonial.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteTestimonial(String id) async {
    try {
      await _dio.delete('/api/admin/testimonials/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<Testimonial> uploadTestimonialImage(
    String id,
    Uint8List imageBytes,
  ) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          imageBytes,
          filename: 'testimonial.jpg',
        ),
      });

      final response = await _dio.post(
        '/api/admin/testimonials/$id/upload-image',
        data: formData,
      );

      return Testimonial.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }
}
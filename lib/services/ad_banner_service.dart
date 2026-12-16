import 'dart:typed_data';
import 'package:dio/dio.dart';

import '../models/ad_banner.dart';
import 'api_client.dart';

class AdBannerService {
  Dio get _dio => ApiClient().dio;

  /// Fetches all ad banners (active & inactive) ordered by `created_at DESC`.
  Future<List<AdBanner>> getBanners() async {
    try {
      final response = await _dio.get('/api/admin/banners/');
      final raw = response.data;
      final List<dynamic> list = raw is List
          ? raw
          : (raw is Map<String, dynamic> && raw['items'] is List
              ? raw['items'] as List<dynamic>
              : const []);

      return list
          .map((e) => AdBanner.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  /// Uploads a new ad banner via `POST /api/admin/banners/upload` (`multipart/form-data`).
  Future<void> uploadBanner({
    required Uint8List fileBytes,
    required String fileName,
    String? title,
    bool isActive = true,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          fileBytes,
          filename: fileName.isEmpty ? 'banner.png' : fileName,
        ),
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        'is_active': isActive.toString(),
      });

      await _dio.post('/api/admin/banners/upload', data: formData);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  /// Updates banner metadata (`title`, `is_active`) via
  /// `PATCH /api/admin/banners/{banner_id}`.
  Future<AdBanner> updateBanner(
    String id, {
    String? title,
    bool? isActive,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (title != null) 'title': title.trim(),
        if (isActive != null) 'is_active': isActive,
      };
      final response = await _dio.patch(
        '/api/admin/banners/$id',
        data: payload,
      );
      return AdBanner.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  /// Deletes a banner via `DELETE /api/admin/banners/{banner_id}`.
  Future<void> deleteBanner(String id) async {
    try {
      await _dio.delete('/api/admin/banners/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }
}

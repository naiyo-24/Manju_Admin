import 'package:dio/dio.dart';
import '../models/ad_banner.dart';
import 'api_client.dart';

class AdBannerService {
  Dio get _dio => ApiClient().dio;

  Future<List<AdBanner>> getBanners() async {
    try {
      final response = await _dio.get('/api/admin/banners/');
      final list = response.data as List;
      return list
          .map((e) => AdBanner.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<AdBanner> uploadBanner(AdBanner banner) async {
    try {
      final bytes = banner.imageBytes;
      if (bytes == null) {
        throw Exception('Please select a banner image.');
      }
      final fileName = (banner.imageFileName?.isNotEmpty ?? false)
          ? banner.imageFileName!
          : 'banner.png';

      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
        if (banner.title.trim().isNotEmpty) 'title': banner.title.trim(),
        'is_active': banner.isActive.toString(),
      });

      final response = await _dio.post(
        '/api/admin/banners/upload',
        data: formData,
      );
      final data = response.data as Map<String, dynamic>;
      return banner.copyWith(
        id: data['banner_id']?.toString() ?? banner.id,
        imageUrl: data['image_url']?.toString() ?? banner.imageUrl,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<AdBanner> updateBanner(AdBanner updated) async {
    try {
      final response = await _dio.patch(
        '/api/admin/banners/${updated.id}',
        data: {
          'title': updated.title.trim(),
          'is_active': updated.isActive,
        },
      );
      return AdBanner.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteBanner(String id) async {
    try {
      await _dio.delete('/api/admin/banners/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }
}

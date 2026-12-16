import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ad_banner.dart';
import '../services/ad_banner_service.dart';

class AdBannerNotifier extends AsyncNotifier<List<AdBanner>> {
  final AdBannerService _service = AdBannerService();

  @override
  Future<List<AdBanner>> build() async {
    return await _service.getBanners();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _service.getBanners());
  }

  Future<void> uploadBanner({
    required Uint8List fileBytes,
    required String fileName,
    String? title,
    bool isActive = true,
  }) async {
    await _service.uploadBanner(
      fileBytes: fileBytes,
      fileName: fileName,
      title: title,
      isActive: isActive,
    );
    final fresh = await _service.getBanners();
    state = AsyncValue.data(fresh);
  }

  Future<void> updateBanner(
    String id, {
    String? title,
    bool? isActive,
  }) async {
    final updated = await _service.updateBanner(
      id,
      title: title,
      isActive: isActive,
    );
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((b) => b.id == id ? updated : b).toList(),
      );
    }
  }

  Future<void> toggleActive(AdBanner banner) async {
    await updateBanner(banner.id, isActive: !banner.isActive);
  }

  Future<void> deleteBanner(String id) async {
    await _service.deleteBanner(id);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.where((b) => b.id != id).toList(),
      );
    }
  }
}

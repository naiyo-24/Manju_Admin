import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ad_banner.dart';
import '../services/ad_banner_service.dart';

class AdBannerNotifier extends AsyncNotifier<List<AdBanner>> {
  final AdBannerService _service = AdBannerService();

  @override
  Future<List<AdBanner>> build() async {
    return _service.getBanners();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _service.getBanners());
  }

  Future<void> addBanner(AdBanner banner) async {
    final created = await _service.uploadBanner(banner);
    final current = state.value ?? const <AdBanner>[];
    if (!current.any((b) => b.id == created.id)) {
      state = AsyncValue.data([created, ...current]);
    }
  }

  Future<void> updateBanner(AdBanner updated) async {
    final saved = await _service.updateBanner(updated);
    final current = state.value ?? const <AdBanner>[];
    state = AsyncValue.data(
      current.map((b) => b.id == saved.id ? saved : b).toList(),
    );
  }

  Future<void> toggleActive(AdBanner banner) async {
    await updateBanner(banner.copyWith(isActive: !banner.isActive));
  }

  Future<void> deleteBanner(String id) async {
    await _service.deleteBanner(id);
    final current = state.value ?? const <AdBanner>[];
    state = AsyncValue.data(current.where((b) => b.id != id).toList());
  }
}

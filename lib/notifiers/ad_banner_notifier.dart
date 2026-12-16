import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/ad_banner.dart';

/// Manages Ad Banner state locally until backend APIs are connected.
class AdBannerNotifier extends AsyncNotifier<List<AdBanner>> {
  final _uuid = const Uuid();

  @override
  Future<List<AdBanner>> build() async {
    return const [];
  }

  Future<void> refresh() async {
    final current = state.value ?? const <AdBanner>[];
    state = AsyncValue.data(current);
  }

  Future<void> addBanner(AdBanner banner) async {
    final created = banner.copyWith(
      id: banner.id.isEmpty ? _uuid.v4() : banner.id,
      createdAt: DateTime.now(),
    );
    final current = state.value ?? const <AdBanner>[];
    state = AsyncValue.data([created, ...current]);
  }

  Future<void> updateBanner(AdBanner updated) async {
    final current = state.value ?? const <AdBanner>[];
    state = AsyncValue.data(
      current.map((b) => b.id == updated.id ? updated : b).toList(),
    );
  }

  Future<void> toggleActive(AdBanner banner) async {
    await updateBanner(banner.copyWith(isActive: !banner.isActive));
  }

  Future<void> deleteBanner(String id) async {
    final current = state.value ?? const <AdBanner>[];
    state = AsyncValue.data(current.where((b) => b.id != id).toList());
  }
}

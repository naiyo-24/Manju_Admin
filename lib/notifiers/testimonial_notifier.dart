import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/testimonial.dart';
import '../services/testimonial_service.dart';

class TestimonialNotifier extends AsyncNotifier<List<Testimonial>> {
  static const int pageSize = 20;
  final TestimonialService _service = TestimonialService();
  bool _hasMore = true;
  bool _isLoadingMore = false;
  int? _totalCount;
  int? _activeCount;

  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;
  int? get totalCount => _totalCount;
  int? get activeCount => _activeCount;

  Future<void> _refreshCounts() async {
    try {
      final all = await _service.getTestimonials(skip: 0, limit: 10000);
      _totalCount = all.length;
      _activeCount = all.where((t) => t.isActive).length;
      if (state.hasValue) {
        state = AsyncValue.data([...state.value!]);
      }
    } catch (_) {}
  }

  @override
  Future<List<Testimonial>> build() async {
    final items = await _service.getTestimonials(skip: 0, limit: pageSize);
    _hasMore = items.length >= pageSize;
    _refreshCounts();
    return items;
  }

  Future<void> loadTestimonials() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final items = await _service.getTestimonials(skip: 0, limit: pageSize);
      _hasMore = items.length >= pageSize;
      _refreshCounts();
      return items;
    });
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore || !state.hasValue) return;
    _isLoadingMore = true;
    final current = state.value!;
    try {
      final next = await _service.getTestimonials(
        skip: current.length,
        limit: pageSize,
      );
      final existingIds = current.map((t) => t.id).toSet();
      final uniqueNew = next.where((t) => !existingIds.contains(t.id)).toList();
      _hasMore = next.length >= pageSize && uniqueNew.isNotEmpty;
      state = AsyncValue.data([...current, ...uniqueNew]);
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<void> addTestimonial(Testimonial newTestimonial) async {
    var created = await _service.createTestimonial(newTestimonial);

    if (newTestimonial.imageBytes != null) {
      created = await _service.uploadTestimonialImage(
        created.id,
        newTestimonial.imageBytes!,
      );
    }

    if (state.hasValue) {
      state = AsyncValue.data([created, ...state.value!]);
    }
    _refreshCounts();
  }

  Future<void> updateTestimonial(
    String id,
    Map<String, dynamic> updates, {
    Uint8List? imageBytes,
  }) async {
    var updated = await _service.updateTestimonial(id, updates);

    if (imageBytes != null) {
      updated = await _service.uploadTestimonialImage(id, imageBytes);
    }

    if (state.hasValue) {
      final updatedList = state.value!.map((item) {
        return item.id == id ? updated : item;
      }).toList();
      state = AsyncValue.data(updatedList);
    }
    _refreshCounts();
  }

  Future<void> toggleActive(Testimonial testimonial) async {
    await updateTestimonial(testimonial.id, {
      'is_active': !testimonial.isActive,
    });
  }

  Future<void> deleteTestimonial(String id) async {
    await _service.deleteTestimonial(id);
    if (state.hasValue) {
      final updatedList =
          state.value!.where((item) => item.id != id).toList();
      state = AsyncValue.data(updatedList);
    }
    _refreshCounts();
  }
}
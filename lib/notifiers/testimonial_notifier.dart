import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/testimonial.dart';
import '../services/testimonial_service.dart';

class TestimonialNotifier extends AsyncNotifier<List<Testimonial>> {
  late final TestimonialService _service;

  @override
  Future<List<Testimonial>> build() async {
    _service = TestimonialService();
    return _service.getTestimonials();
  }

  Future<void> loadTestimonials() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _service.getTestimonials());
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
  }
}
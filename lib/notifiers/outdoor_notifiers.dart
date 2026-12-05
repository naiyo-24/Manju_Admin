import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/outdoor_models.dart';
import '../services/outdoor_service.dart';

class OutdoorDoctorNotifier extends AsyncNotifier<List<OutdoorDoctor>> {
  final OutdoorService _service = OutdoorService();

  @override
  Future<List<OutdoorDoctor>> build() => _service.getDoctors();

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_service.getDoctors);
  }

  Future<OutdoorDoctor> _uploadPendingImages(
    OutdoorDoctor saved,
    OutdoorDoctor source,
  ) async {
    var result = saved;
    if (source.imageBytes != null) {
      final url = await _service.uploadDoctorImage(
        saved.id,
        source.imageBytes!,
        field: 'imageUrl',
        fileName: source.imageFileName ?? 'doctor.jpg',
      );
      result = result.copyWith(imageUrl: url);
    }
    if (source.diseaseImageBytes != null) {
      final url = await _service.uploadDoctorImage(
        saved.id,
        source.diseaseImageBytes!,
        field: 'diseaseImageUrl',
        fileName: source.diseaseImageFileName ?? 'disease.jpg',
      );
      result = result.copyWith(diseaseImageUrl: url);
    }
    return result;
  }

  Future<void> addDoctor(OutdoorDoctor doctor) async {
    var created = await _service.createDoctor(doctor);
    created = await _uploadPendingImages(created, doctor);
    if (state.hasValue) {
      state = AsyncValue.data([created, ...state.value!]);
    }
  }

  Future<void> updateDoctor(OutdoorDoctor doctor) async {
    var updated = await _service.updateDoctor(doctor);
    updated = await _uploadPendingImages(updated, doctor);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((d) => d.id == doctor.id ? updated : d).toList(),
      );
    }
  }

  Future<void> deleteDoctor(String id) async {
    await _service.deleteDoctor(id);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.where((d) => d.id != id).toList(),
      );
    }
  }
}

class OutdoorLabTestNotifier extends AsyncNotifier<List<OutdoorLabTest>> {
  final OutdoorService _service = OutdoorService();

  @override
  Future<List<OutdoorLabTest>> build() => _service.getLabTests();

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_service.getLabTests);
  }

  Future<void> addLabTest(OutdoorLabTest test) async {
    final created = await _service.createLabTest(test);
    if (state.hasValue) {
      state = AsyncValue.data([created, ...state.value!]);
    }
  }

  Future<void> updateLabTest(OutdoorLabTest test) async {
    final updated = await _service.updateLabTest(test);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((t) => t.id == test.id ? updated : t).toList(),
      );
    }
  }

  Future<void> deleteLabTest(String id) async {
    await _service.deleteLabTest(id);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.where((t) => t.id != id).toList(),
      );
    }
  }
}

class OutdoorCategoryNotifier extends AsyncNotifier<List<OutdoorCategory>> {
  final OutdoorService _service = OutdoorService();

  @override
  Future<List<OutdoorCategory>> build() => _service.getCategories();

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_service.getCategories);
  }

  Future<void> addCategory(OutdoorCategory category) async {
    final created = await _service.createCategory(category);
    if (state.hasValue) {
      state = AsyncValue.data([...state.value!, created]);
    }
  }

  Future<void> updateCategory(OutdoorCategory category) async {
    final updated = await _service.updateCategory(category);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((c) => c.id == category.id ? updated : c).toList(),
      );
    }
  }

  Future<void> deleteCategory(String id) async {
    await _service.deleteCategory(id);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.where((c) => c.id != id).toList(),
      );
    }
  }
}

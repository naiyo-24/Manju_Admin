import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/outdoor_models.dart';
import '../providers/outdoor_providers.dart';
import '../services/outdoor_service.dart';

class OutdoorDoctorNotifier extends AsyncNotifier<List<OutdoorDoctor>> {
  final bool isWaiting;
  final OutdoorService _service = OutdoorService();

  OutdoorDoctorNotifier(this.isWaiting);

  @override
  Future<List<OutdoorDoctor>> build() =>
      _service.getDoctors(isWaiting: isWaiting);

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _service.getDoctors(isWaiting: isWaiting));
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
    if (created.isWaiting == isWaiting && state.hasValue) {
      state = AsyncValue.data([created, ...state.value!]);
    } else {
      ref.invalidate(outdoorDoctorProvider(created.isWaiting));
    }
  }

  Future<void> updateDoctor(OutdoorDoctor doctor) async {
    var updated = await _service.updateDoctor(doctor);
    updated = await _uploadPendingImages(updated, doctor);
    if (updated.isWaiting == isWaiting && state.hasValue) {
      final existsHere = state.value!.any((d) => d.id == doctor.id);
      state = AsyncValue.data(
        existsHere
            ? state.value!.map((d) => d.id == doctor.id ? updated : d).toList()
            : [updated, ...state.value!],
      );
    } else {
      if (state.hasValue) {
        state = AsyncValue.data(
          state.value!.where((d) => d.id != doctor.id).toList(),
        );
      }
      ref.invalidate(outdoorDoctorProvider(updated.isWaiting));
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
  final bool isWaiting;
  final OutdoorService _service = OutdoorService();

  OutdoorLabTestNotifier(this.isWaiting);

  @override
  Future<List<OutdoorLabTest>> build() =>
      _service.getLabTests(isWaiting: isWaiting);

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _service.getLabTests(isWaiting: isWaiting),
    );
  }

  Future<void> addLabTest(OutdoorLabTest test) async {
    final created = await _service.createLabTest(test);
    if (created.isWaiting == isWaiting && state.hasValue) {
      state = AsyncValue.data([created, ...state.value!]);
    } else {
      ref.invalidate(outdoorLabTestProvider(created.isWaiting));
    }
  }

  Future<void> updateLabTest(OutdoorLabTest test) async {
    final updated = await _service.updateLabTest(test);
    if (updated.isWaiting == isWaiting && state.hasValue) {
      final existsHere = state.value!.any((t) => t.id == test.id);
      state = AsyncValue.data(
        existsHere
            ? state.value!.map((t) => t.id == test.id ? updated : t).toList()
            : [updated, ...state.value!],
      );
    } else {
      if (state.hasValue) {
        state = AsyncValue.data(
          state.value!.where((t) => t.id != test.id).toList(),
        );
      }
      ref.invalidate(outdoorLabTestProvider(updated.isWaiting));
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
  final bool isWaiting;
  final OutdoorService _service = OutdoorService();

  OutdoorCategoryNotifier(this.isWaiting);

  @override
  Future<List<OutdoorCategory>> build() =>
      _service.getCategories(isWaiting: isWaiting);

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _service.getCategories(isWaiting: isWaiting),
    );
  }

  Future<void> addCategory(OutdoorCategory category) async {
    final created = await _service.createCategory(category);
    if (created.isWaiting == isWaiting && state.hasValue) {
      state = AsyncValue.data([...state.value!, created]);
    } else {
      ref.invalidate(outdoorCategoryProvider(created.isWaiting));
    }
  }

  Future<void> updateCategory(OutdoorCategory category) async {
    final updated = await _service.updateCategory(category);
    if (updated.isWaiting == isWaiting && state.hasValue) {
      final existsHere = state.value!.any((c) => c.id == category.id);
      state = AsyncValue.data(
        existsHere
            ? state.value!.map((c) => c.id == category.id ? updated : c).toList()
            : [...state.value!, updated],
      );
    } else {
      if (state.hasValue) {
        state = AsyncValue.data(
          state.value!.where((c) => c.id != category.id).toList(),
        );
      }
      ref.invalidate(outdoorCategoryProvider(updated.isWaiting));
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

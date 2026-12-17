import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/doctor_department.dart';
import '../services/doctor_department_service.dart';

class DoctorDepartmentNotifier extends AsyncNotifier<List<DoctorDepartment>> {
  final DoctorDepartmentService _service = DoctorDepartmentService();

  @override
  Future<List<DoctorDepartment>> build() async {
    return await _service.getDepartments();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _service.getDepartments());
  }

  Future<DoctorDepartment> addDepartment({
    required String name,
    String? key,
    required String iconKey,
    bool isActive = true,
    int sortOrder = 0,
  }) async {
    final created = await _service.createDepartment(
      name: name,
      key: key ?? DoctorDepartment.normalizeKey(name),
      iconKey: iconKey,
      isActive: isActive,
      sortOrder: sortOrder,
    );
    if (state.hasValue) {
      state = AsyncValue.data([created, ...state.value!]);
    } else {
      state = AsyncValue.data([created]);
    }
    return created;
  }

  Future<DoctorDepartment> updateDepartment(
    String id, {
    String? name,
    String? key,
    String? iconKey,
    bool? isActive,
    int? sortOrder,
  }) async {
    final updated = await _service.updateDepartment(
      id,
      name: name,
      key: key,
      iconKey: iconKey,
      isActive: isActive,
      sortOrder: sortOrder,
    );
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((d) => d.id == id ? updated : d).toList(),
      );
    }
    return updated;
  }

  Future<void> deleteDepartment(String id) async {
    await _service.deleteDepartment(id);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.where((d) => d.id != id).toList(),
      );
    }
  }
}

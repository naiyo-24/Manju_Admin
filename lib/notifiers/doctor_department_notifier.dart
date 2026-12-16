import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/doctor_department.dart';

/// Manages Doctor Departments locally until backend APIs are connected.
class DoctorDepartmentNotifier extends AsyncNotifier<List<DoctorDepartment>> {
  final _uuid = const Uuid();

  static final List<DoctorDepartment> _defaultDepartments = [
    DoctorDepartment(
      id: 'default-general',
      name: 'General Physician',
      key: 'GENERAL_PHYSICIAN',
      iconKey: 'medical_services',
    ),
    DoctorDepartment(
      id: 'default-dermatologist',
      name: 'Dermatologist (Skin)',
      key: 'DERMATOLOGIST',
      iconKey: 'face',
    ),
    DoctorDepartment(
      id: 'default-cardiologist',
      name: 'Cardiologist (Heart)',
      key: 'CARDIOLOGIST',
      iconKey: 'favorite',
    ),
    DoctorDepartment(
      id: 'default-gynecologist',
      name: "Gynecologist (Women's Health)",
      key: 'GYNECOLOGIST',
      iconKey: 'pregnant_woman',
    ),
    DoctorDepartment(
      id: 'default-pediatrician',
      name: 'Pediatrician (Child Specialist)',
      key: 'PEDIATRICIAN',
      iconKey: 'child_care',
    ),
    DoctorDepartment(
      id: 'default-neurologist',
      name: 'Neurologist (Brain & Nerves)',
      key: 'NEUROLOGIST',
      iconKey: 'psychology',
    ),
  ];

  @override
  Future<List<DoctorDepartment>> build() async {
    return List<DoctorDepartment>.from(_defaultDepartments);
  }

  Future<void> refresh() async {
    final current = state.value ?? List<DoctorDepartment>.from(_defaultDepartments);
    state = AsyncValue.data([...current]);
  }

  Future<DoctorDepartment> addDepartment({
    required String name,
    required String iconKey,
  }) async {
    final current = state.value ?? <DoctorDepartment>[];
    final created = DoctorDepartment(
      id: _uuid.v4(),
      name: name.trim(),
      key: DoctorDepartment.normalizeKey(name),
      iconKey: iconKey,
      createdAt: DateTime.now(),
    );
    state = AsyncValue.data([created, ...current]);
    return created;
  }

  Future<void> updateDepartment(DoctorDepartment updated) async {
    final current = state.value ?? <DoctorDepartment>[];
    state = AsyncValue.data(
      current.map((d) => d.id == updated.id ? updated : d).toList(),
    );
  }

  Future<void> deleteDepartment(String id) async {
    final current = state.value ?? <DoctorDepartment>[];
    state = AsyncValue.data(current.where((d) => d.id != id).toList());
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/doctor.dart';
import '../services/doctor_service.dart';

class DoctorNotifier extends AsyncNotifier<List<Doctor>> {
  final DoctorService _doctorService = DoctorService();

  @override
  Future<List<Doctor>> build() async {
    return _fetchDoctors();
  }

  Future<List<Doctor>> _fetchDoctors() async {
    return await _doctorService.getDoctors();
  }

  Future<void> loadDoctors() async {
    state = const AsyncValue.loading();
    try {
      final doctors = await _fetchDoctors();
      state = AsyncValue.data(doctors);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addDoctor(Doctor newDoctor) async {
    try {
      // Send to backend which generates the real ID and returns it
      var createdDoctor = await _doctorService.createDoctor(newDoctor);
      
      // If there is an image, upload it
      if (newDoctor.profilePicture != null) {
        createdDoctor = await _doctorService.uploadDoctorImage(createdDoctor.id, newDoctor.profilePicture!);
      }

      // Update local state to reflect the new addition using the REAL backend object
      if (state.hasValue) {
        state = AsyncValue.data([...state.value!, createdDoctor]);
      }
    } catch (e) {
      debugPrint('Error adding doctor: $e');
      rethrow;
    }
  }

  Future<void> updateDoctor(Doctor doctor) async {
    try {
      await _doctorService.updateDoctor(doctor);
      var updatedDoctor = doctor;
      if (doctor.profilePicture != null) {
        updatedDoctor = await _doctorService.uploadDoctorImage(
          doctor.id,
          doctor.profilePicture!,
        );
      }
      if (state.hasValue) {
        final updatedList = state.value!.map((d) {
          return d.id == doctor.id ? updatedDoctor : d;
        }).toList();
        state = AsyncValue.data(updatedList);
      }
    } catch (e) {
      debugPrint('Error updating doctor: $e');
      rethrow;
    }
  }

  Future<void> deleteDoctor(String id) async {
    try {
      await _doctorService.deleteDoctor(id);
      if (state.hasValue) {
        final updatedList = state.value!.where((d) => d.id != id).toList();
        state = AsyncValue.data(updatedList);
      }
    } catch (e) {
      debugPrint('Error deleting doctor: $e');
      rethrow;
    }
  }
}

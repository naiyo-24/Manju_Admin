import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/doctor.dart';
import '../services/doctor_service.dart';

class DoctorNotifier extends AsyncNotifier<List<Doctor>> {
  static const int pageSize = 20;
  final DoctorService _doctorService = DoctorService();
  bool _hasMore = true;
  bool _isLoadingMore = false;
  int? _totalCount;

  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;
  int? get totalCount => _totalCount;

  Future<void> _refreshCount() async {
    try {
      _totalCount = await _doctorService.getDoctorCount();
      if (state.hasValue) {
        state = AsyncValue.data([...state.value!]);
      }
    } catch (_) {}
  }

  @override
  Future<List<Doctor>> build() async {
    final items = await _fetchDoctors(limit: pageSize, skip: 0);
    _hasMore = items.length >= pageSize;
    _refreshCount();
    return items;
  }

  Future<List<Doctor>> _fetchDoctors({int limit = pageSize, int skip = 0}) async {
    return await _doctorService.getDoctors(limit: limit, skip: skip);
  }

  Future<void> loadDoctors() async {
    state = const AsyncValue.loading();
    try {
      final doctors = await _fetchDoctors(limit: pageSize, skip: 0);
      _hasMore = doctors.length >= pageSize;
      _refreshCount();
      state = AsyncValue.data(doctors);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore || !state.hasValue) return;
    _isLoadingMore = true;
    final current = state.value!;
    try {
      final next = await _fetchDoctors(limit: pageSize, skip: current.length);
      final existingIds = current.map((d) => d.id).toSet();
      final uniqueNew = next.where((d) => !existingIds.contains(d.id)).toList();
      _hasMore = next.length >= pageSize && uniqueNew.isNotEmpty;
      state = AsyncValue.data([...current, ...uniqueNew]);
    } finally {
      _isLoadingMore = false;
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
      _refreshCount();
    } catch (e) {
      debugPrint('Error adding doctor: $e');
      rethrow;
    }
  }

  Future<void> updateDoctor(Doctor doctor) async {
    try {
      var updatedDoctor = await _doctorService.updateDoctor(doctor);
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
      _refreshCount();
    } catch (e) {
      debugPrint('Error deleting doctor: $e');
      rethrow;
    }
  }

  /// Updates live chamber status (`"BERABERI"`, `"RATANPUR"`, or `null`)
  /// and updates the matching doctor immediately in state.
  Future<Doctor> updateChamber(
    String doctorId,
    String? chamberLocation,
  ) async {
    final updated =
        await _doctorService.updateDoctorChamber(doctorId, chamberLocation);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((d) => d.id == doctorId ? updated : d).toList(),
      );
    }
    return updated;
  }
}

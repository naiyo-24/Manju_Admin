import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/appointment.dart';
import '../services/appointment_service.dart';

class AppointmentNotifier extends AsyncNotifier<List<Appointment>> {
  // Initialize directly instead of `late` in build() so provider rebuilds never throw.
  final AppointmentService _service = AppointmentService();

  // Tracks the latest search term to ignore stale out-of-order server responses.
  String _activeSearchQuery = '';

  void prependAppointment(Appointment appointment) {
    final current = state.value ?? [];
    if (current.any((a) => a.id == appointment.id)) return;
    state = AsyncValue.data([appointment, ...current]);
  }

  @override
  Future<List<Appointment>> build() async {
    _activeSearchQuery = '';
    return await _service.getAppointments();
  }

  /// Fetches appointments from the server filtered by [query] (patient name).
  /// When [query] is empty, restores the full appointments list.
  Future<void> searchAppointments(
    String query, {
    String? doctorId,
    String? status,
  }) async {
    final trimmed = query.trim();
    _activeSearchQuery = trimmed;
    state = const AsyncValue.loading();

    final result = await AsyncValue.guard(() {
      if (trimmed.isEmpty) {
        return _service.getAppointments(status: status);
      }
      return _service.searchAppointments(
        trimmed,
        doctorId: doctorId,
        status: status,
      );
    });

    // Drop stale response if the user already typed a newer query.
    if (_activeSearchQuery == trimmed) {
      state = result;
    }
  }

  Future<Appointment?> addAppointment(
    Appointment newAppt, {
    String? patientName,
  }) async {
    try {
      String finalUserId = newAppt.userId;
      final isUuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(finalUserId);
      
      // If the admin entered a phone number instead of a UUID, create a patient profile first
      if (!isUuid) {
        finalUserId = await _service.createGuestUser(patientName ?? 'Walk-in Patient', finalUserId);
      }
      
      final apptToSave = newAppt.copyWith(userId: finalUserId);
      final createdAppt = await _service.createAppointment(apptToSave);
      
      if (state.hasValue) {
        final current = state.value!;
        if (!current.any((a) => a.id == createdAppt.id)) {
          state = AsyncValue.data([...current, createdAppt]);
        }
      }
      return createdAppt;
    } catch (e) {
      debugPrint('Error adding appointment: $e');
      rethrow;
    }
  }

  Future<void> updateAppointment(Appointment appt) async {
    try {
      await _service.updateAppointmentStatus(appt.id, appt.status);
      if (state.hasValue) {
        final updatedList = state.value!.map((a) {
          return a.id == appt.id ? appt : a;
        }).toList();
        state = AsyncValue.data(updatedList);
      }
    } catch (e) {
      debugPrint('Error updating appointment: $e');
      rethrow;
    }
  }

  Future<Appointment> editAppointment(Appointment appt) async {
    try {
      final updated = await _service.updateAppointmentDetails(appt);
      if (state.hasValue) {
        final updatedList = state.value!.map((a) {
          return a.id == appt.id ? updated : a;
        }).toList();
        state = AsyncValue.data(updatedList);
      }
      return updated;
    } catch (e) {
      debugPrint('Error editing appointment: $e');
      rethrow;
    }
  }

  Future<void> deleteAppointment(String id) async {
    try {
      await _service.deleteAppointment(id);
      if (state.hasValue) {
        final updatedList = state.value!.where((a) => a.id != id).toList();
        state = AsyncValue.data(updatedList);
      }
    } catch (e) {
      debugPrint('Error deleting appointment: $e');
      rethrow;
    }
  }

  /// Uploads a prescription file for appointment [id] and updates local state
  /// with the returned appointment (`COMPLETED` + `prescriptionUrl`).
  Future<Appointment> uploadPrescription(
    String id,
    Uint8List fileBytes,
    String fileName,
  ) async {
    final updated = await _service.uploadPrescription(id, fileBytes, fileName);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((a) => a.id == id ? updated : a).toList(),
      );
    }
    return updated;
  }

  /// Fetches the authenticated prescription file bytes and resolved filename
  /// for appointment [id].
  Future<({Uint8List bytes, String fileName})> downloadPrescriptionPdf(
    String id, {
    String? fallbackUrl,
  }) {
    return _service.downloadPrescriptionPdf(id, fallbackUrl: fallbackUrl);
  }

  /// Fetches the actual uploaded prescription file bytes from [prescriptionUrl].
  Future<Uint8List> downloadUploadedPrescription(String prescriptionUrl) {
    return _service.downloadUploadedPrescription(prescriptionUrl);
  }
}

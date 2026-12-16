import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/lab_booking.dart';
import '../services/lab_booking_service.dart';

class LabBookingNotifier extends AsyncNotifier<List<LabBooking>> {
  static const int searchPageSize = 50;
  // Initialize directly instead of `late` in build() so provider rebuilds never throw.
  final LabBookingService _service = LabBookingService();

  // Tracks the latest search term to ignore stale out-of-order server responses.
  String _activeSearchQuery = '';
  String? _activeStatus;
  bool _hasMore = false;
  bool _isLoadingMore = false;

  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;

  void prependLabBooking(LabBooking booking) {
    final current = state.value ?? [];
    if (current.any((b) => b.id == booking.id)) return;
    state = AsyncValue.data([booking, ...current]);
  }

  @override
  Future<List<LabBooking>> build() async {
    _activeSearchQuery = '';
    _activeStatus = null;
    _hasMore = false;
    return await _service.getLabBookings();
  }

  /// Fetches lab bookings from the server filtered by [query] (patient name).
  /// When [query] is empty, restores the full lab bookings list.
  Future<void> searchLabBookings(String query, {String? status}) async {
    final trimmed = query.trim();
    _activeSearchQuery = trimmed;
    _activeStatus = status;
    _hasMore = false;
    state = const AsyncValue.loading();

    final result = await AsyncValue.guard(() {
      if (trimmed.isEmpty) {
        return _service.getLabBookings(status: status);
      }
      return _service.searchLabBookings(
        trimmed,
        status: status,
        limit: searchPageSize,
        offset: 0,
      );
    });

    // Drop stale response if the user already typed a newer query.
    if (_activeSearchQuery == trimmed) {
      if (trimmed.isNotEmpty && result.hasValue) {
        _hasMore = result.value!.length >= searchPageSize;
      }
      state = result;
    }
  }

  /// Loads next page of search results when searching lab bookings.
  Future<void> loadMore() async {
    if (_isLoadingMore ||
        !_hasMore ||
        _activeSearchQuery.isEmpty ||
        !state.hasValue) {
      return;
    }
    _isLoadingMore = true;
    final currentQuery = _activeSearchQuery;
    final currentStatus = _activeStatus;
    final current = state.value!;
    try {
      final next = await _service.searchLabBookings(
        currentQuery,
        status: currentStatus,
        limit: searchPageSize,
        offset: current.length,
      );
      if (_activeSearchQuery == currentQuery) {
        final existingIds = current.map((b) => b.id).toSet();
        final uniqueNew =
            next.where((b) => !existingIds.contains(b.id)).toList();
        _hasMore = next.length >= searchPageSize && uniqueNew.isNotEmpty;
        state = AsyncValue.data([...current, ...uniqueNew]);
      }
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<void> addLabBooking(LabBooking newBooking) async {
    try {
      String finalUserId = newBooking.userId;
      final isUuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(finalUserId);
      
      // If the admin entered a phone number instead of a UUID, create a patient profile first
      if (!isUuid) {
        final patientName = newBooking.formDetails?['patient_name']?.toString() ?? 'Walk-in Patient';
        finalUserId = await _service.createGuestUser(patientName, finalUserId);
      }
      
      final bookingToSave = newBooking.copyWith(userId: finalUserId);
      
      final createdBooking = await _service.createLabBooking(bookingToSave);
      if (state.hasValue &&
          !state.value!.any((b) => b.id == createdBooking.id)) {
        state = AsyncValue.data([createdBooking, ...state.value!]);
      }
    } catch (e) {
      debugPrint('Error adding lab booking: $e');
      rethrow;
    }
  }

  Future<void> updateLabBooking(LabBooking booking) async {
    try {
      await _service.updateLabBookingStatus(booking.id, booking.status);
      if (state.hasValue) {
        final updatedList = state.value!.map((b) {
          return b.id == booking.id ? booking : b;
        }).toList();
        state = AsyncValue.data(updatedList);
      }
    } catch (e) {
      debugPrint('Error updating lab booking: $e');
      rethrow;
    }
  }

  Future<void> editLabBooking(LabBooking booking) async {
    try {
      final updated = await _service.updateLabBookingDetails(booking);
      if (state.hasValue) {
        final updatedList = state.value!.map((b) {
          return b.id == booking.id ? updated : b;
        }).toList();
        state = AsyncValue.data(updatedList);
      }
    } catch (e) {
      debugPrint('Error editing lab booking: $e');
      rethrow;
    }
  }

  Future<void> deleteLabBooking(String id) async {
    try {
      await _service.deleteLabBooking(id);
      if (state.hasValue) {
        final updatedList = state.value!.where((b) => b.id != id).toList();
        state = AsyncValue.data(updatedList);
      }
    } catch (e) {
      debugPrint('Error deleting lab booking: $e');
      rethrow;
    }
  }

  Future<void> uploadReport(String id, Uint8List fileBytes, String fileName) async {
    try {
      final reportUrl = await _service.uploadLabReport(id, fileBytes, fileName);
      if (state.hasValue) {
        final updatedList = state.value!.map((b) {
          if (b.id == id) {
            return b.copyWith(status: 'REPORT_READY', reportUrl: reportUrl);
          }
          return b;
        }).toList();
        state = AsyncValue.data(updatedList);
      }
    } catch (e) {
      debugPrint('Error uploading lab report: $e');
      rethrow;
    }
  }
}

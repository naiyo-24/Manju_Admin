import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/outdoor_models.dart';
import '../../services/outdoor_service.dart';

/// Tracks items deleted on one display scope so the matching item's
/// cross-screen sync toggle on the other scope is disabled.
import 'outdoor_sync_tracker.dart';

class OutdoorDoctorNotifier extends AsyncNotifier<List<OutdoorDoctor>> {
  final DisplayScope scope;
  final OutdoorService _service = OutdoorService();

  OutdoorDoctorNotifier(this.scope);

  @override
  Future<List<OutdoorDoctor>> build() => _service.getDoctors(scope);

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _service.getDoctors(scope));
  }

  Future<OutdoorDoctor> _uploadPendingImages(
    OutdoorDoctor saved,
    OutdoorDoctor source,
  ) async {
    var result = saved;
    if (source.imageBytes != null) {
      final url = await _service.uploadDoctorImage(
        scope,
        saved.id,
        source.imageBytes!,
        field: 'imageUrl',
        fileName: source.imageFileName ?? 'doctor.jpg',
      );
      result = result.copyWith(imageUrl: url);
    }
    if (source.diseaseImageBytes != null) {
      final url = await _service.uploadDoctorImage(
        scope,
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
    var created = await _service.createDoctor(scope, doctor);
    created = await _uploadPendingImages(created, doctor);
    if (state.hasValue) {
      state = AsyncValue.data([created, ...state.value!]);
    }
  }

  /// Updates an existing matching doctor on this scope instead of creating a duplicate.
  Future<void> syncDoctor(
    OutdoorDoctor doctor, {
    DisplayScope? sourceScope,
  }) async {
    OutdoorSyncTracker.clearDeleted(
      scope,
      'doctor',
      OutdoorSyncTracker.doctorKey(doctor),
    );
    final currentList = state.value ?? await _service.getDoctors(scope);
    final match = currentList.where((d) {
      return d.nameEn.trim().toLowerCase() ==
              doctor.nameEn.trim().toLowerCase() &&
          d.name.trim().toLowerCase() == doctor.name.trim().toLowerCase();
    }).firstOrNull;

    // Resolve matching department ID on this scope (avoid cross-table FK errors)
    String? targetCategoryId;
    if (doctor.categoryId != null && sourceScope != null) {
      final sourceCats = await _service.getCategories(sourceScope);
      final srcCat =
          sourceCats.where((c) => c.id == doctor.categoryId).firstOrNull;
      if (srcCat != null) {
        final targetCats = await _service.getCategories(scope);
        targetCategoryId = targetCats
            .where(
              (c) =>
                  c.title.trim().toLowerCase() ==
                      srcCat.title.trim().toLowerCase() ||
                  (srcCat.titleEn != null &&
                      (c.titleEn ?? '').trim().toLowerCase() ==
                          srcCat.titleEn!.trim().toLowerCase()),
            )
            .firstOrNull
            ?.id;
      }
    }

    Uint8List? imageBytes = doctor.imageBytes;
    String? imageFileName = doctor.imageFileName;
    if (imageBytes == null && (doctor.imageUrl?.isNotEmpty ?? false)) {
      final downloaded = await _service.downloadMediaBytes(doctor.imageUrl);
      if (downloaded != null) {
        imageBytes = downloaded.$1;
        imageFileName = downloaded.$2;
      }
    }

    Uint8List? diseaseImageBytes = doctor.diseaseImageBytes;
    String? diseaseImageFileName = doctor.diseaseImageFileName;
    if (diseaseImageBytes == null &&
        (doctor.diseaseImageUrl?.isNotEmpty ?? false)) {
      final downloaded =
          await _service.downloadMediaBytes(doctor.diseaseImageUrl);
      if (downloaded != null) {
        diseaseImageBytes = downloaded.$1;
        diseaseImageFileName = downloaded.$2;
      }
    }

    final payload = OutdoorDoctor(
      id: match?.id ?? '',
      name: doctor.name,
      qualifications: doctor.qualifications,
      experienceBadge: doctor.experienceBadge,
      scheduleDay: doctor.scheduleDay,
      scheduleTime: doctor.scheduleTime,
      address: doctor.address,
      nameEn: doctor.nameEn,
      qualificationsEn: doctor.qualificationsEn,
      experienceBadgeEn: doctor.experienceBadgeEn,
      scheduleDayEn: doctor.scheduleDayEn,
      scheduleTimeEn: doctor.scheduleTimeEn,
      addressEn: doctor.addressEn,
      categoryId: targetCategoryId,
      imageUrl: doctor.imageUrl ?? match?.imageUrl,
      diseaseImageUrl: doctor.diseaseImageUrl ?? match?.diseaseImageUrl,
      isActive: doctor.isActive,
      sortOrder: doctor.sortOrder,
      imageBytes: imageBytes,
      imageFileName: imageFileName,
      diseaseImageBytes: diseaseImageBytes,
      diseaseImageFileName: diseaseImageFileName,
    );

    if (match != null) {
      await updateDoctor(payload);
    } else {
      await addDoctor(payload);
    }
  }

  Future<void> updateDoctor(OutdoorDoctor doctor) async {
    var updated = await _service.updateDoctor(scope, doctor);
    updated = await _uploadPendingImages(updated, doctor);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((d) => d.id == doctor.id ? updated : d).toList(),
      );
    }
  }

  Future<void> deleteDoctor(String id) async {
    final target = state.value?.where((d) => d.id == id).firstOrNull;
    await _service.deleteDoctor(scope, id);
    if (target != null) {
      OutdoorSyncTracker.markDeleted(
        scope,
        'doctor',
        OutdoorSyncTracker.doctorKey(target),
      );
    }
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.where((d) => d.id != id).toList(),
      );
    }
  }
}


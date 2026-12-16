import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/outdoor_models.dart';
import '../services/outdoor_service.dart';

/// Tracks items deleted on one display scope so the matching item's
/// cross-screen sync toggle on the other scope is disabled.
class OutdoorSyncTracker {
  static final Set<String> _deletedKeys = {};

  static String doctorKey(OutdoorDoctor d) =>
      '${d.nameEn.trim().toLowerCase()}|${d.name.trim().toLowerCase()}';

  static String labTestKey(OutdoorLabTest t) =>
      '${t.nameEn.trim().toLowerCase()}|${t.name.trim().toLowerCase()}';

  static String categoryKey(OutdoorCategory c) =>
      '${c.title.trim().toLowerCase()}|${(c.titleEn ?? '').trim().toLowerCase()}';

  static String _entry(DisplayScope scope, String type, String key) =>
      '${scope.name}:$type:$key';

  static void markDeleted(DisplayScope scope, String type, String key) {
    _deletedKeys.add(_entry(scope, type, key));
  }

  static void clearDeleted(DisplayScope scope, String type, String key) {
    _deletedKeys.remove(_entry(scope, type, key));
  }

  static bool isDeletedOnOther(
    DisplayScope currentScope,
    String type,
    String key,
  ) {
    return _deletedKeys.contains(_entry(currentScope.other, type, key));
  }
}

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

class OutdoorLabTestNotifier extends AsyncNotifier<List<OutdoorLabTest>> {
  static const int searchPageSize = 50;
  final DisplayScope scope;
  final OutdoorService _service = OutdoorService();
  String _activeSearchQuery = '';
  bool _hasMore = false;
  bool _isLoadingMore = false;

  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;

  OutdoorLabTestNotifier(this.scope);

  @override
  Future<List<OutdoorLabTest>> build() {
    _activeSearchQuery = '';
    _hasMore = false;
    return _service.getLabTests(scope);
  }

  Future<void> refresh() async {
    _activeSearchQuery = '';
    _hasMore = false;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _service.getLabTests(scope));
  }

  /// Searches outdoor/indoor lab tests on the server; restores full list when empty.
  Future<void> searchLabTests(String query) async {
    final trimmed = query.trim();
    _activeSearchQuery = trimmed;
    _hasMore = false;
    state = const AsyncValue.loading();

    final result = await AsyncValue.guard(() {
      if (trimmed.isEmpty) {
        return _service.getLabTests(scope);
      }
      return _service.searchLabTests(
        scope,
        trimmed,
        limit: searchPageSize,
        offset: 0,
      );
    });

    if (_activeSearchQuery == trimmed) {
      if (trimmed.isNotEmpty && result.hasValue) {
        _hasMore = result.value!.length >= searchPageSize;
      }
      state = result;
    }
  }

  /// Loads next page of search results when searching Outdoor/Indoor lab tests.
  Future<void> loadMore() async {
    if (_isLoadingMore ||
        !_hasMore ||
        _activeSearchQuery.isEmpty ||
        !state.hasValue) {
      return;
    }
    _isLoadingMore = true;
    final currentQuery = _activeSearchQuery;
    final current = state.value!;
    try {
      final next = await _service.searchLabTests(
        scope,
        currentQuery,
        limit: searchPageSize,
        offset: current.length,
      );
      if (_activeSearchQuery == currentQuery) {
        final existingIds = current.map((t) => t.id).toSet();
        final uniqueNew =
            next.where((t) => !existingIds.contains(t.id)).toList();
        _hasMore = next.length >= searchPageSize && uniqueNew.isNotEmpty;
        state = AsyncValue.data([...current, ...uniqueNew]);
      }
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<OutdoorLabTest> _uploadPendingMedia(
    OutdoorLabTest saved,
    OutdoorLabTest source,
  ) async {
    if (source.mediaBytes == null) return saved;
    final res = await _service.uploadLabTestMedia(
      scope,
      saved.id,
      source.mediaBytes!,
      source.mediaFileName ?? 'media.jpg',
    );
    return saved.copyWith(
      imageUrl:
          (res['imageUrl'] ?? res['image_url']) as String? ?? saved.imageUrl,
      videoUrl:
          (res['videoUrl'] ?? res['video_url']) as String? ?? saved.videoUrl,
    );
  }

  Future<void> addLabTest(OutdoorLabTest test) async {
    var created = await _service.createLabTest(scope, test);
    created = await _uploadPendingMedia(created, test);
    if (state.hasValue) {
      state = AsyncValue.data([created, ...state.value!]);
    }
  }

  /// Updates an existing matching lab test on this scope instead of creating a duplicate.
  Future<void> syncLabTest(OutdoorLabTest test) async {
    OutdoorSyncTracker.clearDeleted(
      scope,
      'lab_test',
      OutdoorSyncTracker.labTestKey(test),
    );
    final currentList = state.value ?? await _service.getLabTests(scope);
    final match = currentList.where((t) {
      return t.nameEn.trim().toLowerCase() ==
              test.nameEn.trim().toLowerCase() &&
          t.name.trim().toLowerCase() == test.name.trim().toLowerCase();
    }).firstOrNull;

    var source = test;
    if (source.mediaBytes == null) {
      final existingMediaUrl =
          (source.videoUrl?.isNotEmpty == true)
              ? source.videoUrl
              : source.imageUrl;
      final downloaded = await _service.downloadMediaBytes(existingMediaUrl);
      if (downloaded != null) {
        source = source.copyWith(
          mediaBytes: downloaded.$1,
          mediaFileName: downloaded.$2,
        );
      }
    }

    if (match != null) {
      await updateLabTest(
        source.copyWith(
          id: match.id,
          imageUrl: source.imageUrl ?? match.imageUrl,
          videoUrl: source.videoUrl ?? match.videoUrl,
        ),
      );
    } else {
      await addLabTest(source.copyWith(id: ''));
    }
  }

  Future<void> updateLabTest(OutdoorLabTest test) async {
    var updated = await _service.updateLabTest(scope, test);
    updated = await _uploadPendingMedia(updated, test);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((t) => t.id == test.id ? updated : t).toList(),
      );
    }
  }

  Future<void> deleteLabTest(String id) async {
    final target = state.value?.where((t) => t.id == id).firstOrNull;
    await _service.deleteLabTest(scope, id);
    if (target != null) {
      OutdoorSyncTracker.markDeleted(
        scope,
        'lab_test',
        OutdoorSyncTracker.labTestKey(target),
      );
    }
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.where((t) => t.id != id).toList(),
      );
    }
  }
}

class OutdoorCategoryNotifier extends AsyncNotifier<List<OutdoorCategory>> {
  final DisplayScope scope;
  final OutdoorService _service = OutdoorService();

  OutdoorCategoryNotifier(this.scope);

  @override
  Future<List<OutdoorCategory>> build() => _service.getCategories(scope);

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _service.getCategories(scope));
  }

  Future<OutdoorCategory> _uploadPendingMedia(
    OutdoorCategory saved,
    OutdoorCategory source,
  ) async {
    if (source.mediaBytes == null) return saved;
    final res = await _service.uploadCategoryMedia(
      scope,
      saved.id,
      source.mediaBytes!,
      source.mediaFileName ?? 'media.jpg',
    );
    return saved.copyWith(
      imageUrl:
          (res['imageUrl'] ?? res['image_url']) as String? ?? saved.imageUrl,
      videoUrl:
          (res['videoUrl'] ?? res['video_url']) as String? ?? saved.videoUrl,
    );
  }

  Future<void> addCategory(OutdoorCategory category) async {
    var created = await _service.createCategory(scope, category);
    created = await _uploadPendingMedia(created, category);
    if (state.hasValue) {
      state = AsyncValue.data([...state.value!, created]);
    }
  }

  /// Updates an existing matching department on this scope instead of creating a duplicate.
  Future<void> syncCategory(OutdoorCategory category) async {
    OutdoorSyncTracker.clearDeleted(
      scope,
      'category',
      OutdoorSyncTracker.categoryKey(category),
    );
    final currentList = state.value ?? await _service.getCategories(scope);
    final match = currentList.where((c) {
      return c.title.trim().toLowerCase() ==
              category.title.trim().toLowerCase() &&
          (c.titleEn ?? '').trim().toLowerCase() ==
              (category.titleEn ?? '').trim().toLowerCase();
    }).firstOrNull;

    var source = category;
    if (source.mediaBytes == null) {
      final existingMediaUrl =
          (source.videoUrl?.isNotEmpty == true)
              ? source.videoUrl
              : source.imageUrl;
      final downloaded = await _service.downloadMediaBytes(existingMediaUrl);
      if (downloaded != null) {
        source = source.copyWith(
          mediaBytes: downloaded.$1,
          mediaFileName: downloaded.$2,
        );
      }
    }

    if (match != null) {
      await updateCategory(
        source.copyWith(
          id: match.id,
          imageUrl: source.imageUrl ?? match.imageUrl,
          videoUrl: source.videoUrl ?? match.videoUrl,
        ),
      );
    } else {
      await addCategory(source.copyWith(id: ''));
    }
  }

  Future<void> updateCategory(OutdoorCategory category) async {
    var updated = await _service.updateCategory(scope, category);
    updated = await _uploadPendingMedia(updated, category);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((c) => c.id == category.id ? updated : c).toList(),
      );
    }
  }

  Future<void> deleteCategory(String id) async {
    final target = state.value?.where((c) => c.id == id).firstOrNull;
    await _service.deleteCategory(scope, id);
    if (target != null) {
      OutdoorSyncTracker.markDeleted(
        scope,
        'category',
        OutdoorSyncTracker.categoryKey(target),
      );
    }
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.where((c) => c.id != id).toList(),
      );
    }
  }
}

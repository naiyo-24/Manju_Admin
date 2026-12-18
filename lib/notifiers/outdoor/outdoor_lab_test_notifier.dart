import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/outdoor_models.dart';
import '../../services/outdoor_service.dart';

/// Tracks items deleted on one display scope so the matching item's
/// cross-screen sync toggle on the other scope is disabled.
import 'outdoor_sync_tracker.dart';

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


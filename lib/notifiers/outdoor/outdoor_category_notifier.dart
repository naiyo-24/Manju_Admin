import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/outdoor_models.dart';
import '../../services/outdoor_service.dart';

/// Tracks items deleted on one display scope so the matching item's
/// cross-screen sync toggle on the other scope is disabled.
import 'outdoor_sync_tracker.dart';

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

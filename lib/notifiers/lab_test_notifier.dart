import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/lab_test.dart';
import '../services/lab_test_service.dart';

class LabTestNotifier extends AsyncNotifier<List<LabTest>> {
  static const int pageSize = 20;
  final LabTestService _service = LabTestService();
  String _activeSearchQuery = '';
  String? _activeType;
  bool _hasMore = true;
  bool _isLoadingMore = false;
  int? _totalCount;
  int? _singleCount;
  int? _packageCount;

  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;
  int? get totalCount => _totalCount;
  int? get singleCount => _singleCount;
  int? get packageCount => _packageCount;

  Future<void> _refreshCounts() async {
    try {
      final counts = await _service.getLabTestCounts();
      _totalCount = counts.total;
      _singleCount = counts.singleTests;
      _packageCount = counts.packages;
      if (state.hasValue) {
        // Trigger UI rebuild so stat cards show updated DB totals.
        state = AsyncValue.data([...state.value!]);
      }
    } catch (_) {}
  }

  @override
  Future<List<LabTest>> build() async {
    _activeSearchQuery = '';
    _activeType = null;
    final items = await _service.getLabTests(limit: pageSize, skip: 0);
    _hasMore = items.length >= pageSize;
    _refreshCounts();
    return items;
  }

  /// Searches lab tests & packages on the server; restores page 0 when empty.
  Future<void> searchLabTests(String query, {String? type}) async {
    final trimmed = query.trim();
    _activeSearchQuery = trimmed;
    _activeType = type;
    _hasMore = false;
    state = const AsyncValue.loading();

    final result = await AsyncValue.guard(() {
      if (trimmed.isEmpty) {
        return _service.getLabTests(limit: pageSize, skip: 0);
      }
      return _service.searchLabTests(
        trimmed,
        type: type,
        limit: pageSize,
        offset: 0,
      );
    });

    if (_activeSearchQuery == trimmed && _activeType == type) {
      if (result.hasValue) {
        _hasMore = result.value!.length >= pageSize;
      }
      state = result;
    }
  }

  /// Loads the next page of lab tests (for both catalog listing and search).
  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore || !state.hasValue) return;
    _isLoadingMore = true;
    final currentQuery = _activeSearchQuery;
    final currentType = _activeType;
    final currentItems = state.value!;

    try {
      final next = currentQuery.isEmpty
          ? await _service.getLabTests(
              limit: pageSize,
              skip: currentItems.length,
            )
          : await _service.searchLabTests(
              currentQuery,
              type: currentType,
              limit: pageSize,
              offset: currentItems.length,
            );

      if (_activeSearchQuery == currentQuery && _activeType == currentType) {
        final existingIds = currentItems.map((t) => t.id).toSet();
        final uniqueNew =
            next.where((t) => !existingIds.contains(t.id)).toList();
        _hasMore = next.length >= pageSize && uniqueNew.isNotEmpty;
        state = AsyncValue.data([...currentItems, ...uniqueNew]);
      }
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<void> addLabTest(LabTest newTest) async {
    try {
      final createdTest = await _service.createLabTest(newTest);
      
      if (state.hasValue) {
        state = AsyncValue.data([createdTest, ...state.value!]);
      }
      _refreshCounts();
    } catch (e) {
      debugPrint('Error adding lab test: $e');
      rethrow;
    }
  }

  Future<void> updateLabTest(LabTest test) async {
    try {
      await _service.updateLabTest(test);
      if (state.hasValue) {
        final updatedList = state.value!.map((t) => t.id == test.id ? test : t).toList();
        state = AsyncValue.data(updatedList);
      }
    } catch (e) {
      debugPrint('Error updating lab test: $e');
      rethrow;
    }
  }

  Future<void> deleteLabTest(String id) async {
    try {
      await _service.deleteLabTest(id);
      if (state.hasValue) {
        final updatedList = state.value!.where((t) => t.id != id).toList();
        state = AsyncValue.data(updatedList);
      }
      _refreshCounts();
    } catch (e) {
      debugPrint('Error deleting lab test: $e');
      rethrow;
    }
  }
}

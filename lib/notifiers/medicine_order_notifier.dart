import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/medicine_order.dart';
import '../services/medicine_order_service.dart';

class MedicineOrderNotifier extends AsyncNotifier<List<MedicineOrder>> {
  static const int pageSize = 50;
  final MedicineOrderService _service = MedicineOrderService();

  String _activeQuery = '';
  String? _activeStatus;
  bool _hasMore = true;
  bool _isLoadingMore = false;
  int? _totalCount;
  int? _unclaimedCount;

  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;
  int? get totalCount => _totalCount;
  int? get unclaimedCount => _unclaimedCount;

  Future<void> _refreshCounts() async {
    try {
      final counts = await _service.getOrderCounts();
      _totalCount = counts.total;
      _unclaimedCount = counts.unclaimed;
      if (state.hasValue) {
        state = AsyncValue.data([...state.value!]);
      }
    } catch (_) {}
  }

  @override
  Future<List<MedicineOrder>> build() async {
    _activeQuery = '';
    _activeStatus = null;
    final items = await _service.getMedicineOrders(limit: pageSize, offset: 0);
    _hasMore = items.length >= pageSize;
    _refreshCounts();
    return items;
  }

  Future<List<MedicineOrder>> _fetchPage({
    required String query,
    required String? status,
    required int offset,
  }) {
    if (query.isEmpty) {
      return _service.getMedicineOrders(
        status: status,
        limit: pageSize,
        offset: offset,
      );
    }
    return _service.searchMedicineOrders(
      query,
      status: status,
      limit: pageSize,
      offset: offset,
    );
  }

  /// Searches/filters medicine orders on the backend (`GET /api/admin/medicine-orders/search`).
  Future<void> searchOrders({String? query, String? status}) async {
    final trimmed = (query ?? '').trim();
    _activeQuery = trimmed;
    _activeStatus = status;
    _hasMore = false;
    state = const AsyncValue.loading();

    final result = await AsyncValue.guard(
      () => _fetchPage(query: trimmed, status: status, offset: 0),
    );

    if (_activeQuery == trimmed && _activeStatus == status) {
      if (result.hasValue) {
        _hasMore = result.value!.length >= pageSize;
      }
      state = result;
    }
  }

  /// Loads the next page of medicine orders for large result sets.
  Future<void> loadMore() async {
    if (!_hasMore || _isLoadingMore || !state.hasValue) return;
    _isLoadingMore = true;
    final current = state.value!;
    final querySnapshot = _activeQuery;
    final statusSnapshot = _activeStatus;

    try {
      final nextPage = await _fetchPage(
        query: querySnapshot,
        status: statusSnapshot,
        offset: current.length,
      );
      if (_activeQuery == querySnapshot && _activeStatus == statusSnapshot) {
        _hasMore = nextPage.length >= pageSize;
        state = AsyncValue.data([...current, ...nextPage]);
      }
    } finally {
      _isLoadingMore = false;
    }
  }

  void prependOrder(MedicineOrder order) {
    final current = state.value ?? [];
    if (current.any((o) => o.id == order.id)) return;
    state = AsyncValue.data([order, ...current]);
  }

  Future<void> refresh() {
    _refreshCounts();
    return searchOrders(query: _activeQuery, status: _activeStatus);
  }

  Future<MedicineOrder> acceptOrder(String id) async {
    final updated = await _service.acceptOrder(id);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((o) => o.id == id ? updated : o).toList(),
      );
    }
    _refreshCounts();
    return updated;
  }

  Future<MedicineOrder> updateOrder(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final updated = await _service.updateOrder(id, payload);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.map((o) => o.id == id ? updated : o).toList(),
      );
    }
    return updated;
  }

  Future<void> deleteOrder(String id) async {
    await _service.deleteOrder(id);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.where((o) => o.id != id).toList(),
      );
    }
    _refreshCounts();
  }

  Future<MedicineOrder> createOrder({
    required Uint8List fileBytes,
    required String fileName,
    required String phone,
    String? userId,
    String? patientName,
    String? age,
    String? gender,
    String? deliveryAddress,
    String? notes,
    String? adminNotes,
    double? totalAmount,
    String? status,
  }) async {
    final created = await _service.createOrder(
      fileBytes: fileBytes,
      fileName: fileName,
      phone: phone,
      userId: userId,
      patientName: patientName,
      age: age,
      gender: gender,
      deliveryAddress: deliveryAddress,
      notes: notes,
      adminNotes: adminNotes,
      totalAmount: totalAmount,
      status: status,
    );
    if (state.hasValue && !state.value!.any((o) => o.id == created.id)) {
      state = AsyncValue.data([created, ...state.value!]);
    }
    _refreshCounts();
    return created;
  }

  Future<({Uint8List bytes, String fileName})> downloadPrescription(
    String id, {
    String? fallbackUrl,
  }) {
    return _service.downloadPrescription(id, fallbackUrl: fallbackUrl);
  }

  Future<List<Map<String, dynamic>>> searchCustomers(String query) {
    return _service.searchCustomers(query);
  }
}

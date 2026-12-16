import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_notification.dart';
import '../services/notification_service.dart';

class NotificationNotifier extends AsyncNotifier<List<AppNotification>> {
  static const int pageSize = 50;
  final NotificationService _service = NotificationService();
  bool _hasMore = true;
  bool _isLoadingMore = false;

  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;

  @override
  Future<List<AppNotification>> build() async {
    final page = await _service.getNotifications(limit: pageSize, offset: 0);
    _hasMore = page.items.length >= pageSize;
    return page.items;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final page = await _service.getNotifications(limit: pageSize, offset: 0);
      _hasMore = page.items.length >= pageSize;
      return page.items;
    });
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore || !state.hasValue) return;
    _isLoadingMore = true;
    final current = state.value!;
    try {
      final page = await _service.getNotifications(
        limit: pageSize,
        offset: current.length,
      );
      final existingIds = current.map((n) => n.id).toSet();
      final uniqueNew =
          page.items.where((n) => !existingIds.contains(n.id)).toList();
      _hasMore = page.items.length >= pageSize && uniqueNew.isNotEmpty;
      state = AsyncValue.data([...current, ...uniqueNew]);
    } finally {
      _isLoadingMore = false;
    }
  }

  void prependNotification(AppNotification notification) {
    final current = state.value ?? [];
    if (current.any((n) => n.id == notification.id)) return;
    state = AsyncValue.data([notification, ...current]);
  }

  Future<void> markAsRead(String id) async {
    final current = state.value ?? [];
    state = AsyncValue.data(
      current
          .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
          .toList(),
    );
    await _service.markAsRead(id);
  }

  Future<void> markAllAsRead() async {
    final current = state.value ?? [];
    state = AsyncValue.data(
      current.map((n) => n.copyWith(isRead: true)).toList(),
    );
    await _service.markAllAsRead();
  }
}

final notificationProvider =
    AsyncNotifierProvider<NotificationNotifier, List<AppNotification>>(
  NotificationNotifier.new,
);

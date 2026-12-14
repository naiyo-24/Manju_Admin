import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_notification.dart';
import '../services/notification_service.dart';

class NotificationNotifier extends AsyncNotifier<List<AppNotification>> {
  final NotificationService _service = NotificationService();

  @override
  Future<List<AppNotification>> build() async {
    final page = await _service.getNotifications();
    return page.items;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final page = await _service.getNotifications();
      return page.items;
    });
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

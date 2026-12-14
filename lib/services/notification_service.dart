import 'package:dio/dio.dart';
import '../models/app_notification.dart';
import 'api_client.dart';

class NotificationPage {
  final List<AppNotification> items;
  final int unreadCount;

  const NotificationPage({required this.items, required this.unreadCount});
}

class NotificationService {
  Dio get _dio => ApiClient().dio;

  Future<NotificationPage> getNotifications({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/api/notifications',
        queryParameters: {'limit': limit, 'offset': offset},
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final rawList = (data['items'] ?? data['notifications'] ?? []) as List;
        final items = rawList
            .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
            .toList();
        final unread = data['unread_count'] as int? ??
            items.where((n) => !n.isRead).length;
        return NotificationPage(items: items, unreadCount: unread);
      }
      if (data is List) {
        final items = data
            .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
            .toList();
        return NotificationPage(
          items: items,
          unreadCount: items.where((n) => !n.isRead).length,
        );
      }
      return const NotificationPage(items: [], unreadCount: 0);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return const NotificationPage(items: [], unreadCount: 0);
      }
      throw Exception(ApiClient().handleError(e));
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await _dio.patch('/api/notifications/$id/read');
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return;
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _dio.patch('/api/notifications/read-all');
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return;
      throw Exception(ApiClient().handleError(e));
    }
  }
}

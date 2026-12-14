import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/app_notification.dart';
import '../../../providers/medicine_order_alert_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/admin_app_bar.dart';
import '../../../widgets/neumorphic_loader.dart';
import 'widgets/notification_detail_dialog.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  IconData _iconForType(String type) {
    if (type.contains('MEDICINE')) return Icons.medication_outlined;
    if (type.contains('APPOINTMENT')) return Icons.event_available;
    if (type.contains('LAB')) return Icons.science_outlined;
    return Icons.notifications_outlined;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AdminAppBar(
        title: 'Notifications',
        icon: Icons.notifications_outlined,
        actions: [
          TextButton.icon(
            onPressed: () {
              ref.read(notificationProvider.notifier).markAllAsRead();
              ref.read(medicineOrderAlertProvider.notifier).clearUnread();
            },
            icon: const Icon(
              Icons.done_all,
              size: 18,
              color: AppTheme.primaryGreen,
            ),
            label: const Text(
              'Mark all as read',
              style: TextStyle(
                color: AppTheme.primaryGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.primaryGreen),
            tooltip: 'Refresh',
            onPressed: () => ref.read(notificationProvider.notifier).refresh(),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryGreen,
        onRefresh: () => ref.read(notificationProvider.notifier).refresh(),
        child: notificationsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: NeumorphicLoader(count: 5),
          ),
          error: (err, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Column(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      'Unable to load notifications.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () =>
                          ref.read(notificationProvider.notifier).refresh(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(32),
                children: const [
                  SizedBox(height: 80),
                  Icon(
                    Icons.notifications_none,
                    size: 56,
                    color: AppTheme.textSecondary,
                  ),
                  SizedBox(height: 12),
                  Center(
                    child: Text(
                      'No notifications yet.',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                final isUnread = !item.isRead;

                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () async {
                    if (isUnread) {
                      ref.read(notificationProvider.notifier).markAsRead(item.id);
                    }
                    await showDialog<void>(
                      context: context,
                      builder: (_) =>
                          NotificationDetailDialog(notification: item),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isUnread
                          ? AppTheme.primaryGreen.withValues(alpha: 0.08)
                          : AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isUnread
                            ? AppTheme.primaryGreen.withValues(alpha: 0.35)
                            : AppTheme.accentGreen.withValues(alpha: 0.2),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppTheme.shadowDark,
                          offset: Offset(3, 3),
                          blurRadius: 6,
                        ),
                        BoxShadow(
                          color: Colors.white,
                          offset: Offset(-3, -3),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen.withValues(
                              alpha: isUnread ? 0.16 : 0.08,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _iconForType(item.type),
                            color: AppTheme.primaryGreen,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: isUnread
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _relativeTime(item.createdAt),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  if (isUnread) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: const BoxDecoration(
                                        color: AppTheme.primaryGreen,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (item.message.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  item.message,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/medicine_order_alert_provider.dart';
import '../providers/notification_provider.dart';
import '../themes/app_theme.dart';

class MedicineOrderBellButton extends ConsumerWidget {
  const MedicineOrderBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertState = ref.watch(medicineOrderAlertProvider);
    final notificationsUnread = ref.watch(notificationProvider).maybeWhen(
          data: (list) => list.where((n) => !n.isRead).length,
          orElse: () => 0,
        );
    final badgeCount = notificationsUnread > alertState.unreadCount
        ? notificationsUnread
        : alertState.unreadCount;

    ref.listen<MedicineOrderAlertState>(medicineOrderAlertProvider, (prev, next) {
      if (next.unreadCount > (prev?.unreadCount ?? 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              next.lastAlertMessage ??
                  'New alert from ${next.lastPatientName ?? 'Customer'}!',
            ),
            action: SnackBarAction(
              label: 'View',
              onPressed: () {
                ref.read(medicineOrderAlertProvider.notifier).clearUnread();
                context.go('/notifications');
              },
            ),
          ),
        );
      }
    });

    return IconButton(
      tooltip: 'Notifications',
      onPressed: () {
        ref.read(medicineOrderAlertProvider.notifier).clearUnread();
        context.go('/notifications');
      },
      icon: Badge(
        isLabelVisible: badgeCount > 0,
        label: Text('$badgeCount'),
        child: const Icon(
          Icons.notifications_outlined,
          color: AppTheme.primaryGreen,
        ),
      ),
    );
  }
}

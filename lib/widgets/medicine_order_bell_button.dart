import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/medicine_order_alert_provider.dart';
import '../themes/app_theme.dart';

class MedicineOrderBellButton extends ConsumerWidget {
  const MedicineOrderBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertState = ref.watch(medicineOrderAlertProvider);

    ref.listen<MedicineOrderAlertState>(medicineOrderAlertProvider, (prev, next) {
      if (next.unreadCount > (prev?.unreadCount ?? 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'New Medicine Order from ${next.lastPatientName ?? 'Customer'}!',
            ),
            action: SnackBarAction(
              label: 'View',
              onPressed: () {
                ref.read(medicineOrderAlertProvider.notifier).clearUnread();
                context.go('/medicine-orders');
              },
            ),
          ),
        );
      }
    });

    return IconButton(
      tooltip: 'Medicine Order Notifications',
      onPressed: () {
        ref.read(medicineOrderAlertProvider.notifier).clearUnread();
        context.go('/medicine-orders');
      },
      icon: Badge(
        isLabelVisible: alertState.unreadCount > 0,
        label: Text('${alertState.unreadCount}'),
        child: const Icon(
          Icons.notifications_outlined,
          color: AppTheme.primaryGreen,
        ),
      ),
    );
  }
}

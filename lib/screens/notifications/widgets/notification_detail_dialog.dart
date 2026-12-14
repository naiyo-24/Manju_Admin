import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../models/app_notification.dart';
import '../../../themes/app_theme.dart';

class NotificationDetailDialog extends StatelessWidget {
  final AppNotification notification;

  const NotificationDetailDialog({super.key, required this.notification});

  IconData _iconForType(String type) {
    if (type.contains('MEDICINE')) return Icons.medication_outlined;
    if (type.contains('APPOINTMENT')) return Icons.event_available;
    if (type.contains('LAB')) return Icons.science_outlined;
    return Icons.notifications_outlined;
  }

  ({String label, String route})? _actionForType(String type) {
    if (type.contains('MEDICINE')) {
      return (label: 'View Order', route: '/medicine-orders');
    }
    if (type.contains('APPOINTMENT')) {
      return (label: 'View Appointment', route: '/appointments');
    }
    if (type.contains('LAB')) {
      return (label: 'View Booking', route: '/lab-bookings');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final action = _actionForType(notification.type);
    final formattedTime = DateFormat('MMM dd, yyyy • hh:mm a')
        .format(notification.createdAt);

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _iconForType(notification.type),
                      color: AppTheme.primaryGreen,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notification.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formattedTime,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),
              Text(
                notification.message.isNotEmpty
                    ? notification.message
                    : 'No additional details available.',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppTheme.textPrimary,
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.go(action.route);
                    },
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: Text(
                      action.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

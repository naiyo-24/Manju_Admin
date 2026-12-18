import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/medicine_order.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/neumorphic_card.dart';

class MedicineOrderCard extends StatelessWidget {
  final MedicineOrder order;
  final bool isUnclaimed;
  final bool isAcceptedByMe;
  final bool isLockedByOther;
  final bool isAccepting;
  final bool isDownloading;
  final VoidCallback onTap;
  final VoidCallback onViewPrescription;
  final VoidCallback onAccept;

  const MedicineOrderCard({
    super.key,
    required this.order,
    required this.isUnclaimed,
    required this.isAcceptedByMe,
    required this.isLockedByOther,
    required this.isAccepting,
    required this.isDownloading,
    required this.onTap,
    required this.onViewPrescription,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    final isCancelled = order.status.toUpperCase() == 'CANCELLED';

    return NeumorphicCard(
      padding: 16,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.displayPatientName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.phone} • ${DateFormat('MMM dd, yyyy hh:mm a').format(order.createdAt)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (isCancelled
                          ? AppTheme.pricePink
                          : AppTheme.accentGreen)
                      .withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  MedicineOrder.formatStatus(order.status),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isCancelled
                        ? AppTheme.pricePink
                        : AppTheme.primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (order.totalAmount != null)
                Chip(
                  label: Text(
                    '₹${order.totalAmount!.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              if (isAcceptedByMe)
                const Chip(
                  avatar: Icon(
                    Icons.verified,
                    size: 16,
                    color: AppTheme.primaryGreen,
                  ),
                  label: Text('Accepted by You'),
                ),
              if (isLockedByOther)
                Chip(
                  avatar: const Icon(
                    Icons.lock_outline,
                    size: 16,
                    color: AppTheme.textSecondary,
                  ),
                  label: Text(
                    'Claimed by ${order.acceptedByName ?? 'Another Admin'}',
                  ),
                ),
              if (order.hasPrescription)
                OutlinedButton.icon(
                  onPressed: isDownloading ? null : onViewPrescription,
                  icon: isDownloading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.description_outlined, size: 16),
                  label: const Text('Prescription'),
                ),
              if (isUnclaimed && !isCancelled)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isAccepting ? null : onAccept,
                  icon: isAccepting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Accept Order'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

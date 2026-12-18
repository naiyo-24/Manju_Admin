import 'package:flutter/material.dart';
import '../../../models/lab_test.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/neumorphic_card.dart';

class LabTestCard extends StatelessWidget {
  final LabTest test;
  final bool isCompact;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const LabTestCard({
    super.key,
    required this.test,
    required this.isCompact,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPackage = test.type == 'PACKAGE';

    return NeumorphicCard(
      padding: isCompact ? 12 : 16,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(isCompact ? 10 : 12),
            decoration: BoxDecoration(
              color: isPackage
                  ? AppTheme.pricePink.withValues(alpha: 0.1)
                  : AppTheme.accentGreen.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPackage ? Icons.medical_services : Icons.science,
              size: isCompact ? 20 : 24,
              color: isPackage ? AppTheme.pricePink : AppTheme.accentGreen,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  test.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: isCompact ? 15 : 16,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₹${test.price.toStringAsFixed(0)} • Turnaround: ${test.turnaroundTime}',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: isCompact ? 12 : 13,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: AppTheme.accentGreen),
            tooltip: 'Edit',
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            tooltip: 'Delete',
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

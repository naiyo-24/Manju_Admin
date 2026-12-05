import 'package:flutter/material.dart';
import '../../../themes/app_theme.dart';

/// Displays whether an item targets the Indoor (`isWaiting: true`) or Outdoor (`isWaiting: false`) screen.
class ScreenTypeBadge extends StatelessWidget {
  final bool isWaiting;

  const ScreenTypeBadge({super.key, required this.isWaiting});

  @override
  Widget build(BuildContext context) {
    final color = isWaiting ? AppTheme.primaryGreen : Colors.indigo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        isWaiting ? 'Indoor' : 'Outdoor',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

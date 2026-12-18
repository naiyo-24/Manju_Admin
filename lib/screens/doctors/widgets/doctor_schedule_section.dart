import 'package:flutter/material.dart';
import '../../../themes/app_theme.dart';

class DoctorScheduleSection extends StatelessWidget {
  final Set<String> availableAt;
  final bool disabled;
  final void Function(String location, bool checked) onToggle;

  const DoctorScheduleSection({
    super.key,
    required this.availableAt,
    required this.disabled,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppTheme.shadowInsetDark,
            offset: Offset(3, 3),
            blurRadius: 6,
            spreadRadius: -2,
          ),
          BoxShadow(
            color: Colors.white,
            offset: Offset(-3, -3),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 20,
                color: AppTheme.primaryGreen.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 8),
              const Text(
                'Doctor Available',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppTheme.primaryGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppTheme.primaryGreen,
            title: const Text(
              'Ratanpur',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            value: availableAt.contains('RATANPUR'),
            onChanged: disabled
                ? null
                : (checked) => onToggle('RATANPUR', checked == true),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppTheme.primaryGreen,
            title: const Text(
              'Beraberi',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            value: availableAt.contains('BERABERI'),
            onChanged: disabled
                ? null
                : (checked) => onToggle('BERABERI', checked == true),
          ),
        ],
      ),
    );
  }
}

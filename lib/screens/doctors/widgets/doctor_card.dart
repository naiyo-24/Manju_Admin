import 'package:flutter/material.dart';
import '../../../models/doctor.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/neumorphic_card.dart';

class DoctorCard extends StatelessWidget {
  final Doctor doctor;
  final int bookingsCount;
  final bool isCompact;
  final bool isTogglingChamber;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final void Function(String location, bool value) onToggleChamber;

  const DoctorCard({
    super.key,
    required this.doctor,
    required this.bookingsCount,
    required this.isCompact,
    required this.isTogglingChamber,
    required this.onTap,
    required this.onEdit,
    required this.onToggleChamber,
  });

  Widget _buildChamberToggle({
    required String label,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: value ? AppTheme.primaryGreen : AppTheme.textSecondary,
          ),
        ),
        Switch(
          value: value,
          activeThumbColor: AppTheme.primaryGreen,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onChanged: onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeChamber = doctor.chamberLocation?.toUpperCase();

    return NeumorphicCard(
      padding: isCompact ? 12 : 16,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: isCompact ? 24 : 30,
            backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.1),
            backgroundImage: doctor.imageUrl != null
                ? NetworkImage('${ApiClient.baseUrl}${doctor.imageUrl!}')
                    as ImageProvider
                : (doctor.profilePicture != null
                    ? MemoryImage(doctor.profilePicture!)
                    : null),
            child: (doctor.imageUrl == null && doctor.profilePicture == null)
                ? Icon(
                    Icons.person,
                    size: isCompact ? 24 : 30,
                    color: AppTheme.primaryGreen,
                  )
                : null,
          ),
          SizedBox(width: isCompact ? 12 : 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doctor.name,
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
                  doctor.displaySpecialty,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: isCompact ? 12 : 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 10 : 12,
              vertical: isCompact ? 4 : 6,
            ),
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '₹${doctor.fee.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: isCompact ? 12 : 13,
                color: AppTheme.primaryGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (!isCompact) ...[
            const SizedBox(width: 8),
            _buildChamberToggle(
              label: 'Beraberi',
              value: activeChamber == 'BERABERI',
              onChanged: isTogglingChamber
                  ? null
                  : (val) => onToggleChamber('BERABERI', val),
            ),
            const SizedBox(width: 4),
            _buildChamberToggle(
              label: 'Ratanpur',
              value: activeChamber == 'RATANPUR',
              onChanged: isTogglingChamber
                  ? null
                  : (val) => onToggleChamber('RATANPUR', val),
            ),
          ],
          IconButton(
            icon: const Icon(Icons.edit, color: AppTheme.accentGreen),
            tooltip: 'Edit Doctor',
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}

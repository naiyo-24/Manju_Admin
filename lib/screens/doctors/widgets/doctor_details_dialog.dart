import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';
import '../../../models/doctor.dart';

class DoctorDetailsDialog extends ConsumerWidget {
  final Doctor doctor;
  final int bookingsCount;

  const DoctorDetailsDialog({
    super.key,
    required this.doctor,
    required this.bookingsCount,
  });

  Widget _buildDetailStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.accentGreen, size: 28),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary)),
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 680),
        padding: const EdgeInsets.all(28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Profile Image
              Center(
                child: Container(
                  width: 108,
                  height: 108,
                  decoration: BoxDecoration(
                    color: AppTheme.accentGreen,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.15),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                    image: (doctor.imageUrl != null ||
                            doctor.profilePicture != null)
                        ? DecorationImage(
                            image: doctor.imageUrl != null
                                ? NetworkImage(
                                    '${ApiClient.baseUrl}${doctor.imageUrl!}',
                                  ) as ImageProvider
                                : MemoryImage(doctor.profilePicture!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: (doctor.imageUrl == null &&
                          doctor.profilePicture == null)
                      ? const Center(
                          child: Icon(
                            Icons.person,
                            size: 56,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 18),

              // Name & Specialty
              Text(
                doctor.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.primaryGreen,
                ),
                textAlign: TextAlign.center,
              ),
              if (doctor.specialtyKey.isNotEmpty) ...[
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.accentGreen.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      doctor.displaySpecialty,
                      style: const TextStyle(
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
              if (doctor.qualification.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.school_outlined,
                      size: 16,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        doctor.qualification.trim(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),

              // Stats Card
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: _buildDetailStat(
                        Icons.work_history,
                        doctor.experience.isNotEmpty
                            ? doctor.experience
                            : 'N/A',
                        'Experience',
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 36,
                      color: AppTheme.textSecondary.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: _buildDetailStat(
                        Icons.calendar_month,
                        bookingsCount.toString(),
                        'Bookings',
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 36,
                      color: AppTheme.textSecondary.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: _buildDetailStat(
                        Icons.currency_rupee,
                        doctor.fee.toStringAsFixed(0),
                        'Fee',
                      ),
                    ),
                  ],
                ),
              ),

              // Hospitals (shown once)
              if (doctor.hospitals.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Row(
                  children: [
                    Icon(
                      Icons.local_hospital_outlined,
                      size: 18,
                      color: AppTheme.primaryGreen,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Hospitals',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: doctor.hospitals
                      .map(
                        (h) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.accentGreen.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  AppTheme.primaryGreen.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            h,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.primaryGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],

              // Available At
              if (doctor.availableAt.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: AppTheme.primaryGreen,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Doctor Available',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: doctor.availableAt
                      .map(
                        (loc) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.accentGreen.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  AppTheme.primaryGreen.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            loc == 'RATANPUR'
                                ? 'Ratanpur'
                                : (loc == 'BERABERI' ? 'Beraberi' : loc),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.primaryGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],

              // About section
              if (doctor.about.trim().isNotEmpty) ...[
                const SizedBox(height: 20),
                const Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: AppTheme.primaryGreen,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'About',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  doctor.about.trim(),
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    height: 1.5,
                    fontSize: 13.5,
                  ),
                ),
              ],

              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Close',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

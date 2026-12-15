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
        borderRadius: BorderRadius.circular(32),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Profile Image
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppTheme.accentGreen,
                shape: BoxShape.circle,
                image: (doctor.imageUrl != null || doctor.profilePicture != null)
                    ? DecorationImage(
                        image: doctor.imageUrl != null
                            ? NetworkImage('${ApiClient.baseUrl}${doctor.imageUrl!}') as ImageProvider
                            : MemoryImage(doctor.profilePicture!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: (doctor.imageUrl == null && doctor.profilePicture == null)
                  ? const Center(
                      child: Icon(Icons.person, size: 64, color: Colors.white),
                    )
                  : null,
            ),
            const SizedBox(height: 24),
            Text(
              doctor.name,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.primaryGreen),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            if (doctor.specialtyKey.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.accentGreen.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  doctor.displaySpecialty,
                  style: const TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            // Qualification & Hospitals (if available)
            if (doctor.qualification.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                doctor.qualification,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (doctor.hospitals.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: doctor.hospitals
                    .map(
                      (h) => Chip(
                        label: Text(
                          h,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor:
                            AppTheme.accentGreen.withValues(alpha: 0.14),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 24),
            
            // Stats Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildDetailStat(Icons.work_history, doctor.experience.isNotEmpty ? doctor.experience : 'N/A', 'Experience'),
                _buildDetailStat(Icons.calendar_month, bookingsCount.toString(), 'Bookings'),
                _buildDetailStat(Icons.currency_rupee, doctor.fee.toStringAsFixed(0), 'Fee'),
              ],
            ),
            // Qualification & Hospitals (if available)
            if (doctor.qualification.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                doctor.qualification,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (doctor.hospitals.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: doctor.hospitals
                    .map(
                      (h) => Chip(
                        label: Text(
                          h,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor:
                            AppTheme.accentGreen.withValues(alpha: 0.14),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 24),
            
            // About section
            if (doctor.about.isNotEmpty) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('About', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
              const SizedBox(height: 8),
              Text(
                doctor.about,
                style: const TextStyle(color: AppTheme.textSecondary, height: 1.5),
                textAlign: TextAlign.justify,
              ),
              // Qualification & Hospitals (if available)
            if (doctor.qualification.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                doctor.qualification,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (doctor.hospitals.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: doctor.hospitals
                    .map(
                      (h) => Chip(
                        label: Text(
                          h,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor:
                            AppTheme.accentGreen.withValues(alpha: 0.14),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 24),
            ],
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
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
            ),
          ],
        ),
      ),
    );
  }
}

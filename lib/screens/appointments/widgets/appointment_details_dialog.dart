import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../models/appointment.dart';
import '../../../models/doctor.dart';
import '../../../services/appointment_service.dart';
import '../../../themes/app_theme.dart';
import 'prescription_actions.dart';

class AppointmentDetailsDialog extends ConsumerStatefulWidget {
  final Appointment appt;
  final List<Doctor> doctors;

  const AppointmentDetailsDialog({
    super.key,
    required this.appt,
    required this.doctors,
  });

  @override
  ConsumerState<AppointmentDetailsDialog> createState() =>
      _AppointmentDetailsDialogState();
}

class _AppointmentDetailsDialogState
    extends ConsumerState<AppointmentDetailsDialog> {
  bool _isDownloading = false;
  String? _resolvedPhone;

  @override
  void initState() {
    super.initState();
    _resolvedPhone = widget.appt.displayPhone;
    if (_resolvedPhone == null && widget.appt.userId.isNotEmpty) {
      _loadPhone();
    }
  }

  Future<void> _loadPhone() async {
    final phone =
        await AppointmentService().getUserPhoneById(widget.appt.userId);
    if (mounted && phone != null && phone.isNotEmpty) {
      setState(() => _resolvedPhone = phone);
    }
  }

  String _shortId(String id) {
    final trimmed = id.trim();
    return trimmed.length > 10 ? trimmed.substring(0, 10) : trimmed;
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppTheme.accentGreen, size: 20),
        const SizedBox(width: 12),
        Text(
          '$label:',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final doctor =
        widget.doctors.where((d) => d.id == widget.appt.doctorId).firstOrNull;
    final patientName =
        (widget.appt.formDetails?['patient_name']?.toString().isNotEmpty ??
                false)
            ? widget.appt.formDetails!['patient_name'].toString()
            : 'Not Specified';
    final age =
        (widget.appt.formDetails?['age']?.toString().isNotEmpty ?? false)
            ? widget.appt.formDetails!['age'].toString()
            : 'N/A';
    final gender =
        (widget.appt.formDetails?['gender']?.toString().isNotEmpty ?? false)
            ? widget.appt.formDetails!['gender'].toString()
            : 'N/A';
    final notes =
        (widget.appt.formDetails?['notes']?.toString().isNotEmpty ?? false)
            ? widget.appt.formDetails!['notes'].toString()
            : 'None';
    final phoneDisplay = (_resolvedPhone != null && _resolvedPhone!.isNotEmpty)
        ? _resolvedPhone!
        : 'Not Available';
    final extraDetails = <MapEntry<String, dynamic>>[];
    if (widget.appt.formDetails != null) {
      const handledKeys = {
        'patient_name',
        'age',
        'gender',
        'notes',
        'phone',
        'patient_phone',
      };
      for (final entry in widget.appt.formDetails!.entries) {
        if (!handledKeys.contains(entry.key) &&
            entry.value != null &&
            entry.value.toString().trim().isNotEmpty) {
          extraDetails.add(entry);
        }
      }
    }

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 450),
        padding: const EdgeInsets.all(32),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Appointment Details',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(height: 24),
              _buildInfoRow(
                Icons.badge_outlined,
                'Appointment ID',
                _shortId(widget.appt.id),
              ),
              const SizedBox(height: 12),
              _buildInfoRow(
                Icons.person,
                'Doctor',
                doctor != null ? doctor.name : 'Preferred',
              ),
              if (doctor != null) ...[
                const SizedBox(height: 12),
                _buildInfoRow(
                  Icons.medical_services_outlined,
                  'Specialty',
                  doctor.displaySpecialty,
                ),
              ],
              const SizedBox(height: 12),
              _buildInfoRow(
                Icons.calendar_today,
                'Preferred Date',
                DateFormat('MMM dd, yyyy').format(widget.appt.preferredDate),
              ),
              const SizedBox(height: 12),
              _buildInfoRow(
                Icons.info_outline,
                'Status',
                widget.appt.status.replaceAll('_', ' ').toUpperCase(),
              ),
              const SizedBox(height: 12),
              _buildInfoRow(
                Icons.access_time,
                'Booked On',
                DateFormat('MMM dd, yyyy • hh:mm a').format(widget.appt.createdAt),
              ),
              const SizedBox(height: 24),
              const Text(
                'Patient Info',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(height: 12),
              _buildInfoRow(Icons.personal_injury, 'Patient', patientName),
              const SizedBox(height: 12),
              _buildInfoRow(Icons.phone, 'Phone', phoneDisplay),
              if (widget.appt.userId.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildInfoRow(
                  Icons.fingerprint,
                  'User ID',
                  _shortId(widget.appt.userId),
                ),
              ],
              const SizedBox(height: 12),
              _buildInfoRow(Icons.cake, 'Age / Gender', '$age / $gender'),
              const SizedBox(height: 12),
              _buildInfoRow(Icons.description, 'Notes', notes),
              if (widget.appt.adminNotes != null &&
                  widget.appt.adminNotes!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildInfoRow(
                  Icons.admin_panel_settings_outlined,
                  'Admin Notes',
                  widget.appt.adminNotes!.trim(),
                ),
              ],
              for (final extra in extraDetails) ...[
                const SizedBox(height: 12),
                _buildInfoRow(
                  Icons.list_alt,
                  extra.key.replaceAll('_', ' '),
                  extra.value.toString(),
                ),
              ],
              if (widget.appt.prescriptionUrl != null &&
                  widget.appt.prescriptionUrl!.trim().isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text(
                  'Prescription',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGreen.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.accentGreen.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isPrescriptionPdf(widget.appt.prescriptionUrl!))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              resolvePrescriptionUrl(
                                widget.appt.prescriptionUrl!,
                              ),
                              height: 120,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          Icon(
                            isPrescriptionPdf(widget.appt.prescriptionUrl!)
                                ? Icons.picture_as_pdf
                                : Icons.image,
                            color: AppTheme.primaryGreen,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Prescription Uploaded',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => viewUploadedPrescription(
                              context: context,
                              ref: ref,
                              appointment: widget.appt,
                            ),
                            icon: const Icon(Icons.visibility, size: 18),
                            label: const Text('View'),
                          ),
                          const SizedBox(width: 4),
                          TextButton.icon(
                            onPressed: _isDownloading
                                ? null
                                : () async {
                                    setState(() => _isDownloading = true);
                                    try {
                                      await downloadAppointmentPrescriptionPdf(
                                        context: context,
                                        ref: ref,
                                        appointmentId: widget.appt.id,
                                        fallbackUrl:
                                            widget.appt.prescriptionUrl,
                                      );
                                    } finally {
                                      if (mounted) {
                                        setState(() => _isDownloading = false);
                                      }
                                    }
                                  },
                            icon: _isDownloading
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.download, size: 18),
                            label: const Text('Download'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),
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
      ),
    );
  }
}

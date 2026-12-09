import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import '../../../models/appointment.dart';
import '../../../models/doctor.dart';
import '../../../providers/appointment_provider.dart';
import '../../../widgets/custom_dropdown.dart';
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
  ConsumerState<AppointmentDetailsDialog> createState() => _AppointmentDetailsDialogState();
}

class _AppointmentDetailsDialogState extends ConsumerState<AppointmentDetailsDialog> {
  late Appointment _currentAppt;
  late String selectedStatus;
  bool _isDeleting = false;
  bool _isUploading = false;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _currentAppt = widget.appt;
    selectedStatus = widget.appt.status.toUpperCase();
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppTheme.accentGreen, size: 20),
        const SizedBox(width: 12),
        Text('$label:', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
        const SizedBox(width: 8),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final doctor = widget.doctors.where((d) => d.id == widget.appt.doctorId).firstOrNull;
    final patientName = (widget.appt.formDetails?['patient_name']?.toString().isNotEmpty ?? false) 
        ? widget.appt.formDetails!['patient_name']
        : 'Not Specified';
    final age = (widget.appt.formDetails?['age']?.toString().isNotEmpty ?? false)
        ? widget.appt.formDetails!['age']
        : 'N/A';
    final gender = (widget.appt.formDetails?['gender']?.toString().isNotEmpty ?? false)
        ? widget.appt.formDetails!['gender']
        : 'N/A';
    final notes = (widget.appt.formDetails?['notes']?.toString().isNotEmpty ?? false)
        ? widget.appt.formDetails!['notes']
        : 'None';
    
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
            const Text('Appointment Details', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.primaryGreen)),
            const SizedBox(height: 24),
            
            _buildInfoRow(Icons.person, 'Doctor', doctor != null ? doctor.name : 'Preferred'),
            const SizedBox(height: 16),
            _buildInfoRow(Icons.calendar_today, 'Date', DateFormat('MMM dd, yyyy').format(widget.appt.preferredDate)),
            const SizedBox(height: 16),
            
            // Status Dropdown
            Row(
              children: [
                const Icon(Icons.info_outline, color: AppTheme.accentGreen, size: 20),
                const SizedBox(width: 12),
                const Text('Status:', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
                const SizedBox(width: 8),
                Expanded(
                  child: CustomDropdown<String>(
                    value: selectedStatus,
                    hint: '--Select Status--',
                    items: ['PENDING_CONFIRMATION', 'CONFIRMED', 'AGENT_ASSIGNED', 'REPORT_READY', 'COMPLETED', 'CANCELLED']
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.replaceAll('_', ' ')),
                            ))
                        .toList(),
                    onChanged: (val) async {
                      if (val != null) {
                        final prev = selectedStatus;
                        setState(() => selectedStatus = val);
                        try {
                          await ref
                              .read(appointmentProvider.notifier)
                              .updateAppointment(
                                _currentAppt.copyWith(status: val),
                              );
                        } catch (e) {
                          if (mounted) {
                            setState(() => selectedStatus = prev);
                          }
                          if (context.mounted) {
                            showErrorSnackBar(context, e);
                          }
                        }
                      }
                    },
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            const Text('Patient Info', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primaryGreen)),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.personal_injury, 'Patient', patientName),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.cake, 'Age/Gender', '$age / $gender'),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.description, 'Notes', notes),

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
            if (_currentAppt.prescriptionUrl != null &&
                _currentAppt.prescriptionUrl!.trim().isNotEmpty) ...[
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
                    if (!isPrescriptionPdf(_currentAppt.prescriptionUrl!))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            resolvePrescriptionUrl(
                              _currentAppt.prescriptionUrl!,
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
                          isPrescriptionPdf(_currentAppt.prescriptionUrl!)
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
                            appointment: _currentAppt,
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
                                      appointmentId: _currentAppt.id,
                                      fallbackUrl: _currentAppt.prescriptionUrl,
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
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryGreen,
                  side: const BorderSide(color: AppTheme.primaryGreen),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _isUploading
                    ? null
                    : () async {
                        setState(() => _isUploading = true);
                        try {
                          final updated = await pickAndUploadPrescription(
                            context: context,
                            ref: ref,
                            appointmentId: _currentAppt.id,
                          );
                          if (updated != null && mounted) {
                            setState(() {
                              _currentAppt = updated;
                              selectedStatus = updated.status.toUpperCase();
                            });
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _isUploading = false);
                          }
                        }
                      },
                icon: _isUploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file),
                label: Text(
                  _isUploading
                      ? 'Uploading...'
                      : (_currentAppt.prescriptionUrl != null &&
                              _currentAppt.prescriptionUrl!.isNotEmpty
                          ? 'Replace Prescription'
                          : 'Upload Prescription (PDF/Image)'),
                ),
              ),
            ),
            
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.pricePink,
                      side: const BorderSide(color: AppTheme.pricePink),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete Appointment?', style: TextStyle(color: AppTheme.primaryGreen)),
                          content: const Text('Are you sure you want to delete this appointment? This action cannot be undone.', style: TextStyle(color: AppTheme.textPrimary)),
                          backgroundColor: AppTheme.backgroundColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('No', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.pricePink,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: _isDeleting ? null : () async {
                                setState(() => _isDeleting = true);
                                try {
                                  await ref.read(appointmentProvider.notifier).deleteAppointment(widget.appt.id);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  if (context.mounted) Navigator.pop(context);
                                } catch (e) {
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  if (context.mounted) {
                                    showErrorSnackBar(context, e);
                                  }
                                } finally {
                                  if (context.mounted) setState(() => _isDeleting = false);
                                }
                              },
                              child: _isDeleting 
                                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Text('Yes, Delete', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      );
                    },
                    child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}

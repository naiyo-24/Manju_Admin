import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/lab_booking.dart';
import '../../../services/appointment_service.dart';
import '../../../themes/app_theme.dart';

class LabBookingDetailsDialog extends StatefulWidget {
  final LabBooking booking;

  const LabBookingDetailsDialog({
    super.key,
    required this.booking,
  });

  @override
  State<LabBookingDetailsDialog> createState() =>
      _LabBookingDetailsDialogState();
}

class _LabBookingDetailsDialogState extends State<LabBookingDetailsDialog> {
  String? _resolvedPhone;

  @override
  void initState() {
    super.initState();
    _resolvedPhone = widget.booking.displayPhone;
    if (_resolvedPhone == null && widget.booking.userId.isNotEmpty) {
      _loadPhone();
    }
  }

  Future<void> _loadPhone() async {
    final phone =
        await AppointmentService().getUserPhoneById(widget.booking.userId);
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
    final booking = widget.booking;
    final phoneDisplay = (_resolvedPhone != null && _resolvedPhone!.isNotEmpty)
        ? _resolvedPhone!
        : 'Not Available';
    final patientName =
        (booking.formDetails?['patient_name']?.toString().isNotEmpty ?? false)
            ? booking.formDetails!['patient_name'].toString()
            : 'Not Specified';
    final age =
        (booking.formDetails?['age']?.toString().isNotEmpty ?? false)
            ? booking.formDetails!['age'].toString()
            : 'N/A';
    final gender =
        (booking.formDetails?['gender']?.toString().isNotEmpty ?? false)
            ? booking.formDetails!['gender'].toString()
            : 'N/A';
    final notes =
        (booking.formDetails?['notes']?.toString().isNotEmpty ?? false)
            ? booking.formDetails!['notes'].toString()
            : 'None';

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 460;

          return Container(
            constraints: const BoxConstraints(maxWidth: 500, maxHeight: 750),
            padding: EdgeInsets.all(isCompact ? 16 : 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lab Booking Details',
                  style: TextStyle(
                    fontSize: isCompact ? 20 : 24,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: ListView(
                    clipBehavior: Clip.hardEdge,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    children: [
                      _buildInfoRow(
                        Icons.badge_outlined,
                        'Booking ID',
                        _shortId(booking.id),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.calendar_today,
                        'Date',
                        DateFormat('MMM dd, yyyy')
                            .format(booking.preferredDate),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.info_outline,
                        'Status',
                        booking.status.replaceAll('_', ' ').toUpperCase(),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Patient Info',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.personal_injury,
                        'Patient',
                        patientName,
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.phone,
                        'Phone',
                        phoneDisplay,
                      ),
                      if (booking.userId.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _buildInfoRow(
                          Icons.fingerprint,
                          'User ID',
                          _shortId(booking.userId),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.cake,
                        'Age/Gender',
                        '$age / $gender',
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(Icons.description, 'Notes', notes),
                      if (booking.adminNotes != null &&
                          booking.adminNotes!.trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _buildInfoRow(
                          Icons.admin_panel_settings_outlined,
                          'Admin Notes',
                          booking.adminNotes!.trim(),
                        ),
                      ],
                      const SizedBox(height: 24),
                      const Text(
                        'Cart Items',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.accentGreen.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          children: [
                            ...booking.bookedItems.map((item) {
                              return ListTile(
                                leading: Icon(
                                  item['type'] == 'PACKAGE'
                                      ? Icons.medical_services
                                      : Icons.science,
                                  color: AppTheme.accentGreen,
                                ),
                                title: Text(
                                  item['title'] ?? 'Unknown Test',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(item['type'] ?? ''),
                                trailing: Text(
                                  '₹${item['price']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryGreen,
                                    fontSize: 16,
                                  ),
                                ),
                              );
                            }),
                            const Divider(height: 1),
                            ListTile(
                              title: const Text(
                                'Total Amount',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              trailing: Text(
                                '₹${booking.totalAmount}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryGreen,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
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
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

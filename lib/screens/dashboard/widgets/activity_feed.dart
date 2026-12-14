import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/appointment.dart';
import '../../../models/doctor.dart';
import '../../../models/lab_booking.dart';
import '../../../models/lab_test.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/neumorphic_card.dart';
import '../../appointments/widgets/appointment_details_dialog.dart';
import '../../doctors/widgets/doctor_details_dialog.dart';
import '../../lab_bookings/widgets/lab_booking_details_dialog.dart';
import '../../lab_tests/widgets/add_lab_test_dialog.dart';

class ActivityFeedItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final DateTime? timestamp;
  final VoidCallback onTap;

  const ActivityFeedItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.timestamp,
    required this.onTap,
  });
}

String formatActivityTime(DateTime? timestamp) {
  if (timestamp == null) return 'Active';
  final local = timestamp.toLocal();
  final diff = DateTime.now().difference(local);
  if (diff.isNegative || diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat('MMM dd').format(local);
}

/// Builds clickable activity items from appointments, lab bookings, doctors,
/// and lab tests. When [last24HoursOnly] is `true`, only dated activities from
/// the last 24 hours are included.
List<ActivityFeedItem> buildActivityFeedItems({
  required BuildContext context,
  required List<Doctor> doctors,
  required List<Appointment> appointments,
  required List<LabBooking> labBookings,
  required List<LabTest> labTests,
  bool last24HoursOnly = false,
}) {
  final cutoff = DateTime.now().subtract(const Duration(hours: 24));
  final List<ActivityFeedItem> datedItems = [];

  for (final appt in appointments) {
    if (last24HoursOnly && appt.createdAt.isBefore(cutoff)) continue;
    final patientName =
        (appt.formDetails?['patient_name']?.toString().isNotEmpty ?? false)
            ? appt.formDetails!['patient_name'].toString()
            : 'Patient';
    final doctor = doctors.where((d) => d.id == appt.doctorId).firstOrNull;
    final doctorName = doctor != null ? 'Dr. ${doctor.name}' : 'Preferred';
    final isCompleted = appt.status.toUpperCase() == 'COMPLETED';

    datedItems.add(
      ActivityFeedItem(
        title: isCompleted ? 'Appointment Completed' : 'Appointment Booked',
        subtitle: '$patientName • $doctorName',
        icon: isCompleted ? Icons.check_circle : Icons.event_available,
        color: isCompleted ? AppTheme.primaryGreen : AppTheme.accentGreen,
        timestamp: appt.createdAt,
        onTap: () => showDialog(
          context: context,
          builder: (_) =>
              AppointmentDetailsDialog(appt: appt, doctors: doctors),
        ),
      ),
    );
  }

  for (final booking in labBookings) {
    if (last24HoursOnly && booking.createdAt.isBefore(cutoff)) continue;
    final patientName =
        (booking.formDetails?['patient_name']?.toString().isNotEmpty ?? false)
            ? booking.formDetails!['patient_name'].toString()
            : 'Patient';
    final upperStatus = booking.status.toUpperCase();
    final isDone = upperStatus == 'REPORT_READY' || upperStatus == 'COMPLETED';
    final firstTest = booking.bookedItems.isNotEmpty
        ? (booking.bookedItems.first['title']?.toString() ?? 'Lab Test')
        : 'Lab Test';
    final extraCount = booking.bookedItems.length - 1;
    final testSummary =
        extraCount > 0 ? '$firstTest +$extraCount more' : firstTest;

    datedItems.add(
      ActivityFeedItem(
        title: upperStatus == 'REPORT_READY'
            ? 'Lab Report Ready'
            : (upperStatus == 'COMPLETED'
                ? 'Lab Test Completed'
                : 'New Lab Booking'),
        subtitle: '$patientName • $testSummary',
        icon: isDone ? Icons.assignment_turned_in : Icons.science,
        color: isDone ? AppTheme.primaryGreen : Colors.blue[700]!,
        timestamp: booking.createdAt,
        onTap: () => showDialog(
          context: context,
          builder: (_) => LabBookingDetailsDialog(booking: booking),
        ),
      ),
    );
  }

  datedItems.sort((a, b) => b.timestamp!.compareTo(a.timestamp!));

  if (last24HoursOnly) {
    return datedItems;
  }

  final List<ActivityFeedItem> catalogItems = [];
  for (final doctor in doctors.reversed) {
    final bookingsCount =
        appointments.where((a) => a.doctorId == doctor.id).length;
    catalogItems.add(
      ActivityFeedItem(
        title: 'Doctor Registered',
        subtitle: 'Dr. ${doctor.name} (${doctor.displaySpecialty})',
        icon: Icons.person_add,
        color: AppTheme.primaryGreen,
        timestamp: null,
        onTap: () => showDialog(
          context: context,
          builder: (_) => DoctorDetailsDialog(
            doctor: doctor,
            bookingsCount: bookingsCount,
          ),
        ),
      ),
    );
  }

  for (final test in labTests.reversed) {
    final isPackage = test.type == 'PACKAGE';
    catalogItems.add(
      ActivityFeedItem(
        title: isPackage ? 'Health Package Added' : 'Lab Test Added',
        subtitle: '${test.title} • ₹${test.price}',
        icon: isPackage ? Icons.medical_services : Icons.biotech,
        color: AppTheme.accentGreen,
        timestamp: null,
        onTap: () => showDialog(
          context: context,
          builder: (_) => AddLabTestDialog(
            isPackage: isPackage,
            existingTest: test,
          ),
        ),
      ),
    );
  }

  return [...datedItems, ...catalogItems];
}

class ActivityFeedList extends StatelessWidget {
  final List<ActivityFeedItem> activities;
  final String emptyMessage;
  final bool shrinkWrap;

  const ActivityFeedList({
    super.key,
    required this.activities,
    this.emptyMessage = 'No recent activity yet.',
    this.shrinkWrap = true,
  });

  @override
  Widget build(BuildContext context) {
    if (activities.isEmpty) {
      return NeumorphicCard(
        padding: 20,
        child: Center(
          child: Text(
            emptyMessage,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap
          ? const NeverScrollableScrollPhysics()
          : const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
      itemCount: activities.length,
      itemBuilder: (context, index) {
        final activity = activities[index];
        final iconColor = activity.color;

        return Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 500;
              final timeLabel = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatActivityTime(activity.timestamp),
                    style: TextStyle(
                      fontSize: isCompact ? 11 : 12,
                      color: AppTheme.accentGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: AppTheme.textSecondary.withValues(alpha: 0.6),
                  ),
                ],
              );

              return NeumorphicCard(
                padding: isCompact ? 12 : 16,
                onTap: activity.onTap,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.all(isCompact ? 10 : 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            iconColor.withValues(alpha: 0.2),
                            iconColor.withValues(alpha: 0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: iconColor.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        activity.icon,
                        color: iconColor,
                        size: isCompact ? 20 : 24,
                      ),
                    ),
                    SizedBox(width: isCompact ? 12 : 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  activity.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: isCompact ? 14 : 15,
                                  ),
                                ),
                              ),
                              if (isCompact) ...[
                                const SizedBox(width: 8),
                                timeLabel,
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            activity.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.textSecondary
                                  .withValues(alpha: 0.8),
                              fontSize: isCompact ? 12 : 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isCompact) ...[
                      const SizedBox(width: 12),
                      timeLabel,
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

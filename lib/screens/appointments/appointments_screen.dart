import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/neumorphic_card.dart';
import '../../models/doctor.dart';
import '../../widgets/neumorphic_loader.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/doctor_provider.dart';
import 'widgets/add_appointment_dialog.dart';
import 'widgets/appointment_details_dialog.dart';

class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apptsAsync = ref.watch(appointmentProvider);
    final doctorsAsync = ref.watch(doctorProvider);

    final List<Doctor> doctorsList = doctorsAsync.maybeWhen(
      data: (docs) => docs,
      orElse: () => [],
    );

    return Scaffold(
      appBar: const AdminAppBar(
        title: 'Appointments',
        icon: Icons.event_available,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () {
          showDialog(
            context: context,
            builder: (ctx) => const AddAppointmentDialog(),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Book Appointment'),
      ),
      body: Padding(
        padding: AppTheme.defaultScreenPadding,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: AdminStatCard(
                    title: 'Total Bookings', 
                    value: apptsAsync.maybeWhen(
                      data: (appts) => appts.length.toString(),
                      orElse: () => '...',
                    ), 
                    icon: Icons.calendar_month
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'Completed', 
                    value: apptsAsync.maybeWhen(
                      data: (appts) => appts.where((a) => a.status.toUpperCase() == 'COMPLETED').length.toString(),
                      orElse: () => '...',
                    ), 
                    icon: Icons.check_circle, 
                    iconColor: AppTheme.accentGreen
                  )
                ),
              ],
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Recent Bookings', style: Theme.of(context).textTheme.titleLarge),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: apptsAsync.when(
                loading: () => const NeumorphicLoader(),
                error: (err, stack) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.red))),
                data: (appts) {
                  if (appts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_month_outlined, size: 80, color: AppTheme.textSecondary.withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          const Text('No appointments booked yet.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                        ],
                      ),
                    );
                  }
                  
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 500;

                      return ListView.separated(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 88),
                        itemCount: appts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final appt = appts[index];
                          final doctor = doctorsList
                              .where((d) => d.id == appt.doctorId)
                              .firstOrNull;
                          final doctorName =
                              doctor != null ? doctor.name : 'Unknown Doctor';
                          final isCompleted =
                              appt.status.toUpperCase() == 'COMPLETED';

                          final statusBadge = Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompact ? 10 : 12,
                              vertical: isCompact ? 4 : 6,
                            ),
                            decoration: BoxDecoration(
                              color: isCompleted
                                  ? AppTheme.accentGreen.withValues(alpha: 0.2)
                                  : AppTheme.pricePink.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              appt.status.toUpperCase(),
                              style: TextStyle(
                                fontSize: isCompact ? 11 : 12,
                                color: isCompleted
                                    ? AppTheme.primaryGreen
                                    : AppTheme.pricePink,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );

                          final editButton = IconButton(
                            icon: const Icon(
                              Icons.edit,
                              color: AppTheme.accentGreen,
                            ),
                            tooltip: 'Edit Appointment',
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (ctx) => AddAppointmentDialog(
                                  existingAppointment: appt,
                                ),
                              );
                            },
                          );

                          return NeumorphicCard(
                            padding: isCompact ? 12 : 16,
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (ctx) => AppointmentDetailsDialog(
                                  appt: appt,
                                  doctors: doctorsList,
                                ),
                              );
                            },
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: isCompact ? 20 : 22,
                                  backgroundColor: AppTheme.accentGreen,
                                  child: Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: isCompact ? 20 : 24,
                                  ),
                                ),
                                SizedBox(width: isCompact ? 12 : 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        doctorName,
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
                                        DateFormat('MMM dd, yyyy')
                                            .format(appt.preferredDate),
                                        style: TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: isCompact ? 12 : 13,
                                        ),
                                      ),
                                      if (isCompact) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            statusBadge,
                                            editButton,
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (!isCompact) ...[
                                  const SizedBox(width: 12),
                                  statusBadge,
                                  const SizedBox(width: 4),
                                  editButton,
                                ],
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

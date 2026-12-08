import 'dart:async';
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
import 'widgets/prescription_actions.dart';

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends ConsumerState<AppointmentsScreen> {
  static const String _preferredFilterKey = '__PREFERRED__';
  String? _selectedDoctorId;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  String? _uploadingAppointmentId;
  String? _downloadingAppointmentId;

  @override
  void dispose() {
    // Cancel any pending debounce timer and dispose controller to prevent leaks.
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Debounces user input (350 ms) before calling the server-side search API
  /// so rapid typing does not trigger a network request on every keystroke.
  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final doctorFilter =
          _selectedDoctorId == _preferredFilterKey ? null : _selectedDoctorId;
      ref
          .read(appointmentProvider.notifier)
          .searchAppointments(value, doctorId: doctorFilter);
    });
  }

  /// Clears the active search query and immediately reloads all appointments.
  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _searchQuery = '');
    final doctorFilter =
        _selectedDoctorId == _preferredFilterKey ? null : _selectedDoctorId;
    ref
        .read(appointmentProvider.notifier)
        .searchAppointments('', doctorId: doctorFilter);
  }

  @override
  Widget build(BuildContext context) {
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Recent Bookings',
                    style: Theme.of(context).textTheme.titleLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                PopupMenuButton<String>(
                  tooltip: 'Filter by Doctor',
                  color: AppTheme.backgroundColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onSelected: (value) {
                    setState(() {
                      _selectedDoctorId = value == 'ALL' ? null : value;
                    });
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem<String>(
                      value: 'ALL',
                      child: Text('All Doctors'),
                    ),
                    const PopupMenuItem<String>(
                      value: _preferredFilterKey,
                      child: Text('Preferred'),
                    ),
                    ...doctorsList.map(
                      (doc) => PopupMenuItem<String>(
                        value: doc.id,
                        child: Text(
                          doc.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppTheme.shadowInsetDark,
                          offset: Offset(2, 2),
                          blurRadius: 4,
                          spreadRadius: -1,
                        ),
                        BoxShadow(
                          color: Colors.white,
                          offset: Offset(-2, -2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.filter_list,
                          size: 18,
                          color: AppTheme.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 130),
                          child: Text(
                            _selectedDoctorId == null
                                ? 'All Doctors'
                                : (_selectedDoctorId == _preferredFilterKey
                                    ? 'Preferred'
                                    : (doctorsList
                                            .where(
                                              (d) => d.id == _selectedDoctorId,
                                            )
                                            .firstOrNull
                                            ?.name ??
                                        'Doctor')),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.arrow_drop_down,
                          size: 18,
                          color: AppTheme.primaryGreen,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search by patient name...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Clear search',
                        onPressed: _clearSearch,
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: apptsAsync.when(
                loading: () => const NeumorphicLoader(),
                error: (err, stack) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.red))),
                data: (appts) {
                  // Server already filtered by patient name; apply local doctor filter if active.
                  final filteredAppts = _selectedDoctorId == null
                      ? appts
                      : (_selectedDoctorId == _preferredFilterKey
                          ? appts
                              .where(
                                (a) => doctorsList
                                    .every((d) => d.id != a.doctorId),
                              )
                              .toList()
                          : appts
                              .where((a) => a.doctorId == _selectedDoctorId)
                              .toList());

                  if (filteredAppts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_month_outlined, size: 80, color: AppTheme.textSecondary.withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          Text(
                            _selectedDoctorId == null
                                ? 'No appointments booked yet.'
                                : 'No appointments found for this filter.',
                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                          ),
                          if (_selectedDoctorId != null) ...[
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _selectedDoctorId = null),
                              child: const Text('Show All Doctors'),
                            ),
                          ],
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
                        itemCount: filteredAppts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final appt = filteredAppts[index];
                          final patientName =
                              (appt.formDetails?['patient_name']
                                          ?.toString()
                                          .isNotEmpty ??
                                      false)
                                  ? appt.formDetails!['patient_name']
                                      .toString()
                                  : 'Unknown Patient';
                          final doctor = doctorsList
                              .where((d) => d.id == appt.doctorId)
                              .firstOrNull;
                          final doctorName =
                              doctor != null ? doctor.name : 'Preferred';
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

                          final hasPrescription =
                              appt.prescriptionUrl != null &&
                                  appt.prescriptionUrl!.trim().isNotEmpty;
                          final isUploading =
                              _uploadingAppointmentId == appt.id;
                          final isDownloading =
                              _downloadingAppointmentId == appt.id;

                          final cardActions = Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: isUploading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.upload_file,
                                        color: AppTheme.primaryGreen,
                                      ),
                                tooltip: 'Upload Prescription',
                                onPressed: isUploading
                                    ? null
                                    : () async {
                                        setState(
                                          () => _uploadingAppointmentId =
                                              appt.id,
                                        );
                                        try {
                                          await pickAndUploadPrescription(
                                            context: context,
                                            ref: ref,
                                            appointmentId: appt.id,
                                          );
                                        } finally {
                                          if (mounted) {
                                            setState(
                                              () => _uploadingAppointmentId =
                                                  null,
                                            );
                                          }
                                        }
                                      },
                              ),
                              if (hasPrescription) ...[
                                IconButton(
                                  icon: const Icon(
                                    Icons.visibility,
                                    color: AppTheme.accentGreen,
                                  ),
                                  tooltip: 'View Prescription',
                                  onPressed: () => viewUploadedPrescription(
                                    context: context,
                                    ref: ref,
                                    appointment: appt,
                                  ),
                                ),
                                IconButton(
                                  icon: isDownloading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.download,
                                          color: AppTheme.primaryGreen,
                                        ),
                                  tooltip: 'Download Prescription PDF',
                                  onPressed: isDownloading
                                      ? null
                                      : () async {
                                          setState(
                                            () => _downloadingAppointmentId =
                                                appt.id,
                                          );
                                          try {
                                            await downloadAppointmentPrescriptionPdf(
                                              context: context,
                                              ref: ref,
                                              appointmentId: appt.id,
                                            );
                                          } finally {
                                            if (mounted) {
                                              setState(
                                                () =>
                                                    _downloadingAppointmentId =
                                                        null,
                                              );
                                            }
                                          }
                                        },
                                ),
                              ],
                              IconButton(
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
                              ),
                            ],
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
                                        patientName,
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
                                        '$doctorName • ${DateFormat('MMM dd, yyyy').format(appt.preferredDate)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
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
                                              cardActions,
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
                                    cardActions,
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

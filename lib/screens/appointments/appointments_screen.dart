import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';
import '../../widgets/error_feedback.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/neumorphic_card.dart';
import '../../models/appointment.dart';
import '../../models/doctor.dart';
import '../../widgets/neumorphic_loader.dart';
import '../../widgets/responsive_split_pane.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/doctor_provider.dart';
import 'widgets/add_appointment_dialog.dart';
import 'widgets/appointment_details_dialog.dart';

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends ConsumerState<AppointmentsScreen> {
  static const String _preferredFilterKey = '__PREFERRED__';
  String? _selectedDoctorId;
  String? _selectedStatus;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  Appointment? _editingAppointment;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    // Cancel any pending debounce timer and dispose controller to prevent leaks.
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 250) {
      final notifier = ref.read(appointmentProvider.notifier);
      if (notifier.hasMore && !notifier.isLoadingMore) {
        setState(() {});
        notifier.loadMore().then((_) {
          if (mounted) setState(() {});
        });
      }
    }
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
    listenForAsyncError(context, ref, appointmentProvider);
    final apptsAsync = ref.watch(appointmentProvider);
    final doctorsAsync = ref.watch(doctorProvider);

    final List<Doctor> doctorsList = doctorsAsync.maybeWhen(
      data: (docs) => docs,
      orElse: () => [],
    );

    final isWide = ResponsiveSplitPane.isWide(context);

    return Scaffold(
      appBar: AdminAppBar(
        title: 'Appointments',
        icon: Icons.event_available,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(appointmentProvider),
          ),
        ],
      ),
      floatingActionButton: (isWide && _editingAppointment != null)
          ? null
          : FloatingActionButton.extended(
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
      body: ResponsiveSplitPane(
        sidePanel: _editingAppointment != null
            ? AddAppointmentDialog(
                key: ValueKey(_editingAppointment!.id),
                existingAppointment: _editingAppointment,
                embedded: true,
                onClose: () => setState(() => _editingAppointment = null),
              )
            : null,
        mainContent: Padding(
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
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  tooltip: 'Filter by Status',
                  color: AppTheme.backgroundColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onSelected: (value) {
                    setState(() {
                      _selectedStatus = value == 'ALL' ? null : value;
                    });
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem<String>(
                      value: 'ALL',
                      child: Text('All Statuses'),
                    ),
                    PopupMenuItem<String>(
                      value: 'PENDING_CONFIRMATION',
                      child: Text('Pending Confirmation'),
                    ),
                    PopupMenuItem<String>(
                      value: 'CONFIRMED',
                      child: Text('Confirmed'),
                    ),
                    PopupMenuItem<String>(
                      value: 'COMPLETED',
                      child: Text('Completed'),
                    ),
                    PopupMenuItem<String>(
                      value: 'CANCELLED',
                      child: Text('Cancelled'),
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
                          Icons.tune,
                          size: 18,
                          color: AppTheme.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _selectedStatus ?? 'All Statuses',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryGreen,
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
                error: (err, stack) => ErrorFallbackView(
                  message: 'Unable to load appointments.',
                  onRetry: () => ref.invalidate(appointmentProvider),
                ),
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
                              .toList())
                      .where((a) =>
                          _selectedStatus == null ||
                          a.status.toUpperCase() == _selectedStatus)
                      .toList();

                  if (filteredAppts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_month_outlined, size: 80, color: AppTheme.textSecondary.withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          Text(
                            (_selectedDoctorId == null &&
                                    _selectedStatus == null)
                                ? 'No appointments booked yet.'
                                : 'No appointments found for this filter.',
                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                          ),
                          if (_selectedDoctorId != null ||
                              _selectedStatus != null) ...[
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: () => setState(() {
                                _selectedDoctorId = null;
                                _selectedStatus = null;
                              }),
                              child: const Text('Clear Filters'),
                            ),
                          ],
                        ],
                      ),
                    );
                  }
                  
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 500;
                      final notifier = ref.read(appointmentProvider.notifier);
                      final showLoadMore = notifier.hasMore;

                      return RefreshIndicator(
                        color: AppTheme.primaryGreen,
                        onRefresh: () async {
                          await Future.wait([
                            ref
                                .refresh(appointmentProvider.future)
                                .then<void>((_) {}, onError: (_) {}),
                            ref
                                .refresh(doctorProvider.future)
                                .then<void>((_) {}, onError: (_) {}),
                          ]);
                        },
                        child: ListView.separated(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 88),
                        itemCount: filteredAppts.length + (showLoadMore ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          if (index == filteredAppts.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: notifier.isLoadingMore
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppTheme.primaryGreen,
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            );
                          }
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
                          final isCancelled =
                              appt.status.toUpperCase() == 'CANCELLED';

                          final statusBadge = Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompact ? 10 : 12,
                              vertical: isCompact ? 4 : 6,
                            ),
                            decoration: BoxDecoration(
                              color: isCancelled
                                  ? Colors.red.withValues(alpha: 0.15)
                                  : isCompleted
                                      ? AppTheme.accentGreen
                                          .withValues(alpha: 0.2)
                                      : AppTheme.pricePink
                                          .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              appt.status.toUpperCase(),
                              style: TextStyle(
                                fontSize: isCompact ? 11 : 12,
                                color: isCancelled
                                    ? Colors.red
                                    : isCompleted
                                        ? AppTheme.primaryGreen
                                        : AppTheme.pricePink,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );

                          final editButton = isCancelled
                              ? const SizedBox.shrink()
                              : IconButton(
                            icon: const Icon(
                              Icons.edit,
                              color: AppTheme.accentGreen,
                            ),
                            tooltip: 'Edit Appointment',
                            onPressed: () {
                              if (isWide) {
                                setState(() => _editingAppointment = appt);
                              } else {
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AddAppointmentDialog(
                                    existingAppointment: appt,
                                  ),
                                );
                              }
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
                                      if (appt.displayNote != null) ...[
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryGreen
                                                .withValues(alpha: 0.06),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Icon(
                                                Icons.note_alt_outlined,
                                                size: 14,
                                                color: AppTheme.primaryGreen,
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Note: ${appt.displayNote!}',
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppTheme.textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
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
                      ),
                    );
                  },
                );
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

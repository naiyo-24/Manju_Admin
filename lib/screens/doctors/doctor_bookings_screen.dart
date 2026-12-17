import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/api_client.dart';
import '../../models/doctor.dart';
import '../../themes/app_theme.dart';
import '../../widgets/error_feedback.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/neumorphic_card.dart';
import '../../widgets/neumorphic_loader.dart';
import '../../providers/doctor_provider.dart';
import '../../providers/appointment_provider.dart';
import 'widgets/add_doctor_dialog.dart';
import 'widgets/doctor_details_dialog.dart';

class DoctorBookingsScreen extends ConsumerStatefulWidget {
  const DoctorBookingsScreen({super.key});

  @override
  ConsumerState<DoctorBookingsScreen> createState() =>
      _DoctorBookingsScreenState();
}

class _DoctorBookingsScreenState extends ConsumerState<DoctorBookingsScreen> {
  static const double _wideBreakpoint = 850;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = '';
  Doctor? _editingDoctor;
  final Set<String> _togglingChamberIds = {};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 250) {
      final notifier = ref.read(doctorProvider.notifier);
      if (notifier.hasMore && !notifier.isLoadingMore) {
        setState(() {});
        notifier.loadMore().then((_) {
          if (mounted) setState(() {});
        });
      }
    }
  }

  void _openEditDoctor(Doctor doctor, {required bool isWide}) {
    if (isWide) {
      setState(() => _editingDoctor = doctor);
    } else {
      showDialog(
        context: context,
        builder: (ctx) => AddDoctorDialog(existingDoctor: doctor),
      );
    }
  }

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

  Future<void> _onToggleChamber(
    Doctor doctor,
    String targetLocation,
    bool enabled,
  ) async {
    if (_togglingChamberIds.contains(doctor.id)) return;
    setState(() => _togglingChamberIds.add(doctor.id));
    try {
      await ref
          .read(doctorProvider.notifier)
          .updateChamber(doctor.id, enabled ? targetLocation : null);
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) {
        setState(() => _togglingChamberIds.remove(doctor.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, doctorProvider);
    final doctorsAsync = ref.watch(doctorProvider);
    final appointmentsAsync = ref.watch(appointmentProvider);
    final isWideScreen = MediaQuery.of(context).size.width >= _wideBreakpoint;

    return Scaffold(
      appBar: AdminAppBar(
        title: 'Doctors',
        icon: Icons.health_and_safety,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () {
              ref.invalidate(doctorProvider);
              ref.invalidate(appointmentProvider);
            },
          ),
          IconButton(
            icon: const Icon(Icons.file_download),
            tooltip: 'Download CSV',
            onPressed: () async {
              if (!doctorsAsync.hasValue) return;

              final doctors = doctorsAsync.value!;
              final List<List<dynamic>> csvData = [
                ['ID', 'Name', 'Specialty', 'Experience', 'Fee', 'About'],
                ...doctors.map((d) => [
                  d.id,
                  d.name,
                  d.specialtyKey,
                  d.experience,
                  d.fee,
                  d.about,
                ]),
              ];

              final String csvString = Csv().encode(csvData);
              final Uint8List bytes = utf8.encoder.convert(csvString);

              try {
                await FilePicker.saveFile(
                  fileName: 'doctors_list.csv',
                  bytes: bytes,
                  type: FileType.custom,
                  allowedExtensions: ['csv'],
                );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('CSV download complete')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error downloading CSV: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
      floatingActionButton: (isWideScreen && _editingDoctor != null)
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => const AddDoctorDialog(),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Doctor'),
            ),
      body: LayoutBuilder(
        builder: (context, screenConstraints) {
          final isWide = screenConstraints.maxWidth >= _wideBreakpoint;
          final showSideEditor = isWide && _editingDoctor != null;

          return Row(
            children: [
              Expanded(
                child: Padding(
                  padding: AppTheme.defaultScreenPadding,
                  child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: AdminStatCard(
                    title: 'Total Doctors', 
                    value: ref.read(doctorProvider.notifier).totalCount
                            ?.toString() ??
                        doctorsAsync.maybeWhen(
                          data: (docs) => docs.length.toString(),
                          orElse: () => '...',
                        ),
                    icon: Icons.person
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'Total Appointments', 
                    value: appointmentsAsync.maybeWhen(
                      data: (appts) => appts.length.toString(),
                      orElse: () => '0',
                    ),
                    icon: Icons.calendar_today, 
                    iconColor: AppTheme.accentGreen
                  )
                ),
              ],
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Registered Doctors', style: Theme.of(context).textTheme.titleLarge),
            ),
            const SizedBox(height: 12),
            // Client-side search bar: filters already-loaded doctors in memory.
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search doctors by name or specialty...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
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
              child: doctorsAsync.when(
                loading: () => const NeumorphicLoader(),
                error: (err, stack) => ErrorFallbackView(
                  message: 'Unable to load doctors.',
                  onRetry: () => ref.invalidate(doctorProvider),
                ),
                data: (doctors) {
                  // Filter doctors locally by name or specialty key.
                  final query = _searchQuery.trim().toLowerCase();
                  final filteredDoctors = query.isEmpty
                      ? doctors
                      : doctors.where((d) {
                          return d.name.toLowerCase().contains(query) ||
                              d.specialtyKey.toLowerCase().contains(query) ||
                              d.displaySpecialty.toLowerCase().contains(query);
                        }).toList();

                  if (doctors.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.people_outline, size: 80, color: AppTheme.textSecondary.withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          const Text('No doctors registered yet.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                        ],
                      ),
                    );
                  }

                  if (filteredDoctors.isEmpty) {
                    return Center(
                      child: Text(
                        'No doctors found for "$_searchQuery"',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 16,
                        ),
                      ),
                    );
                  }
                  
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 620;
                      final notifier = ref.read(doctorProvider.notifier);
                      final showLoadMore = notifier.hasMore;

                      return RefreshIndicator(
                        color: AppTheme.primaryGreen,
                        onRefresh: () async {
                          await Future.wait([
                            ref
                                .refresh(doctorProvider.future)
                                .then<void>((_) {}, onError: (_) {}),
                            ref
                                .refresh(appointmentProvider.future)
                                .then<void>((_) {}, onError: (_) {}),
                          ]);
                        },
                        child: ListView.separated(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 88),
                        itemCount: filteredDoctors.length + (showLoadMore ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          if (index == filteredDoctors.length) {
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
                          final doctor = filteredDoctors[index];
                          final doctorBookings = appointmentsAsync.maybeWhen(
                            data: (appts) => appts
                                .where((a) => a.doctorId == doctor.id)
                                .length,
                            orElse: () => 0,
                          );

                          final feeBadge = Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompact ? 10 : 12,
                              vertical: isCompact ? 4 : 6,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.primaryGreen.withValues(alpha: 0.1),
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
                          );

                          final editButton = IconButton(
                            icon: const Icon(
                              Icons.edit,
                              color: AppTheme.accentGreen,
                            ),
                            tooltip: 'Edit Doctor',
                            onPressed: () =>
                                _openEditDoctor(doctor, isWide: isWide),
                          );

                          final activeChamber =
                              doctor.chamberLocation?.toUpperCase();
                          final isTogglingChamber =
                              _togglingChamberIds.contains(doctor.id);
                          final chamberToggles = Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildChamberToggle(
                                label: 'Beraberi',
                                value: activeChamber == 'BERABERI',
                                onChanged: isTogglingChamber
                                    ? null
                                    : (val) => _onToggleChamber(
                                          doctor,
                                          'BERABERI',
                                          val,
                                        ),
                              ),
                              const SizedBox(width: 4),
                              _buildChamberToggle(
                                label: 'Ratanpur',
                                value: activeChamber == 'RATANPUR',
                                onChanged: isTogglingChamber
                                    ? null
                                    : (val) => _onToggleChamber(
                                          doctor,
                                          'RATANPUR',
                                          val,
                                        ),
                              ),
                            ],
                          );

                          return NeumorphicCard(
                            padding: isCompact ? 12 : 16,
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (ctx) => DoctorDetailsDialog(
                                  doctor: doctor,
                                  bookingsCount: doctorBookings,
                                ),
                              );
                            },
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: isCompact ? 24 : 30,
                                  backgroundColor: AppTheme.primaryGreen
                                      .withValues(alpha: 0.1),
                                  backgroundImage: doctor.imageUrl != null
                                      ? NetworkImage(
                                          '${ApiClient.baseUrl}${doctor.imageUrl!}',
                                        ) as ImageProvider
                                      : (doctor.profilePicture != null
                                          ? MemoryImage(doctor.profilePicture!)
                                          : null),
                                  child: (doctor.imageUrl == null &&
                                          doctor.profilePicture == null)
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                      if (doctor.availableAt.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: doctor.availableAt
                                              .map(
                                                (loc) => Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.accentGreen
                                                        .withValues(
                                                            alpha: 0.14),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: Text(
                                                    loc == 'RATANPUR'
                                                        ? 'Ratanpur'
                                                        : (loc == 'BERABERI'
                                                            ? 'Beraberi'
                                                            : loc),
                                                    style: const TextStyle(
                                                      fontSize: 10.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppTheme
                                                          .primaryGreen,
                                                    ),
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                        ),
                                      ],
                                      if (isCompact) ...[
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            feeBadge,
                                            const Spacer(),
                                            chamberToggles,
                                            const SizedBox(width: 4),
                                            editButton,
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (!isCompact) ...[
                                  const SizedBox(width: 12),
                                  feeBadge,
                                  const SizedBox(width: 10),
                                  chamberToggles,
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
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                child: showSideEditor
                    ? SizedBox(
                        width: screenConstraints.maxWidth * 0.5,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                          child: AddDoctorDialog(
                            key: ValueKey(_editingDoctor!.id),
                            existingDoctor: _editingDoctor,
                            embedded: true,
                            onClose: () =>
                                setState(() => _editingDoctor = null),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          );
        },
      ),
    );
  }
}

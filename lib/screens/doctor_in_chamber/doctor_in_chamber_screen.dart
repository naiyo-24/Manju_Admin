import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/doctor.dart';
import '../../providers/doctor_in_chamber_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../services/api_client.dart';
import '../../themes/app_theme.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/client_search_bar.dart';
import '../../widgets/error_feedback.dart';
import '../../widgets/neumorphic_card.dart';
import '../../widgets/neumorphic_loader.dart';

class DoctorInChamberScreen extends ConsumerStatefulWidget {
  const DoctorInChamberScreen({super.key});

  @override
  ConsumerState<DoctorInChamberScreen> createState() =>
      _DoctorInChamberScreenState();
}

class _DoctorInChamberScreenState extends ConsumerState<DoctorInChamberScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  String _searchQuery = '';
  ChamberLocation _selectedLocation = ChamberLocation.beraberi;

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

  Future<void> _downloadChamberCsv({
    required ChamberLocation location,
    required List<Doctor> allDoctors,
    required Map<String, ChamberLocation?> chamberMap,
  }) async {
    final label = location == ChamberLocation.beraberi ? 'Beraberi' : 'Ratanpur';
    final availableDoctors =
        allDoctors.where((d) => chamberMap[d.id] == location).toList();

    if (availableDoctors.isEmpty) {
      showErrorSnackBar(
        context,
        'No doctors currently available in $label chamber.',
      );
      return;
    }

    final List<List<dynamic>> csvData = [
      [
        'ID',
        'Name',
        'Specialty',
        'Qualification',
        'Hospitals',
        'Experience',
        'Fee',
        'Chamber',
      ],
      ...availableDoctors.map(
        (d) => [
          d.id,
          d.name,
          d.displaySpecialty,
          d.qualification,
          d.hospitals.join(', '),
          d.experience,
          d.fee,
          label,
        ],
      ),
    ];

    final csvString = Csv().encode(csvData);
    final bytes = Uint8List.fromList(utf8.encoder.convert(csvString));

    try {
      await FilePicker.saveFile(
        fileName: '${location.name}_doctors_in_chamber.csv',
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Downloaded ${availableDoctors.length} $label chamber doctor(s).',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    }
  }

  Widget _buildFilterKpiCard({
    required String title,
    required int count,
    required bool isSelected,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: isSelected
              ? AppTheme.primaryGreen.withValues(alpha: 0.08)
              : Colors.transparent,
          border: Border.all(
            color: isSelected ? AppTheme.primaryGreen : Colors.transparent,
            width: 2.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                    blurRadius: 16,
                    spreadRadius: 2,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Stack(
          children: [
            AdminStatCard(
              title: title,
              value: count.toString(),
              icon: Icons.location_on_outlined,
              iconColor: iconColor,
              onTap: onTap,
            ),
            if (isSelected)
              Positioned(
                top: 8,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check, size: 12, color: Colors.white),
                      SizedBox(width: 3),
                      Text(
                        'Active',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, doctorProvider);
    final doctorsAsync = ref.watch(doctorProvider);
    final chamberMap = ref.watch(doctorInChamberProvider);
    final doctorNotifier = ref.read(doctorProvider.notifier);

    final beraberiCount =
        chamberMap.values.where((v) => v == ChamberLocation.beraberi).length;
    final ratanpurCount =
        chamberMap.values.where((v) => v == ChamberLocation.ratanpur).length;

    return Scaffold(
      appBar: AdminAppBar(
        title: 'Dr. in Chamber',
        icon: Icons.meeting_room_outlined,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(doctorProvider),
          ),
        ],
      ),
      body: Padding(
        padding: AppTheme.defaultScreenPadding,
        child: Column(
          children: [
            Row(
              children: [
                _buildFilterKpiCard(
                  title: 'Beraberi',
                  count: beraberiCount,
                  isSelected: _selectedLocation == ChamberLocation.beraberi,
                  iconColor: AppTheme.primaryGreen,
                  onTap: () => setState(
                    () => _selectedLocation = ChamberLocation.beraberi,
                  ),
                ),
                const SizedBox(width: 16),
                _buildFilterKpiCard(
                  title: 'Ratanpur',
                  count: ratanpurCount,
                  isSelected: _selectedLocation == ChamberLocation.ratanpur,
                  iconColor: AppTheme.accentGreen,
                  onTap: () => setState(
                    () => _selectedLocation = ChamberLocation.ratanpur,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClientSearchBar(
              controller: _searchController,
              query: _searchQuery,
              hintText: 'Search doctors...',
              onChanged: (v) => setState(() => _searchQuery = v),
              onClear: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: !doctorsAsync.hasValue
                        ? null
                        : () => _downloadChamberCsv(
                              location: ChamberLocation.beraberi,
                              allDoctors: doctorsAsync.value!,
                              chamberMap: chamberMap,
                            ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryGreen,
                      side: BorderSide(
                        color: _selectedLocation == ChamberLocation.beraberi
                            ? AppTheme.primaryGreen
                            : AppTheme.primaryGreen.withValues(alpha: 0.4),
                        width: _selectedLocation == ChamberLocation.beraberi
                            ? 1.5
                            : 1,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text(
                      'Download Beraberi CSV',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: !doctorsAsync.hasValue
                        ? null
                        : () => _downloadChamberCsv(
                              location: ChamberLocation.ratanpur,
                              allDoctors: doctorsAsync.value!,
                              chamberMap: chamberMap,
                            ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryGreen,
                      side: BorderSide(
                        color: _selectedLocation == ChamberLocation.ratanpur
                            ? AppTheme.primaryGreen
                            : AppTheme.primaryGreen.withValues(alpha: 0.4),
                        width: _selectedLocation == ChamberLocation.ratanpur
                            ? 1.5
                            : 1,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text(
                      'Download Ratanpur CSV',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: doctorsAsync.when(
                loading: () => const NeumorphicLoader(count: 4),
                error: (err, _) => ErrorFallbackView(
                  message: 'Unable to load doctors.',
                  onRetry: () => ref.invalidate(doctorProvider),
                ),
                data: (doctors) {
                  final query = _searchQuery.trim().toLowerCase();
                  final filtered = doctors.where((d) {
                    if (query.isNotEmpty) {
                      // Global search across all doctors regardless of selected chamber.
                      return d.name.toLowerCase().contains(query) ||
                          d.displaySpecialty.toLowerCase().contains(query) ||
                          d.specialtyKey.toLowerCase().contains(query);
                    }
                    return chamberMap[d.id] == _selectedLocation;
                  }).toList();

                  if (filtered.isEmpty) {
                    return RefreshIndicator(
                      color: AppTheme.primaryGreen,
                      onRefresh: () => ref
                          .refresh(doctorProvider.future)
                          .then<void>((_) {}, onError: (_) {}),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 100),
                          Center(
                            child: Text(
                              'No doctors found.',
                              style: TextStyle(color: AppTheme.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final showLoadMore = doctorNotifier.hasMore;

                  return RefreshIndicator(
                    color: AppTheme.primaryGreen,
                    onRefresh: () => ref
                        .refresh(doctorProvider.future)
                        .then<void>((_) {}, onError: (_) {}),
                    child: ListView.separated(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 24),
                      itemCount: filtered.length + (showLoadMore ? 1 : 0),
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (index == filtered.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Center(
                              child: doctorNotifier.isLoadingMore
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

                        final doctor = filtered[index];
                        final activeChamber = chamberMap[doctor.id];
                        final statusText =
                            activeChamber == ChamberLocation.beraberi
                                ? 'In Beraberi Chamber'
                                : (activeChamber == ChamberLocation.ratanpur
                                    ? 'In Ratanpur Chamber'
                                    : 'Not in Chamber');
                        final imageUrl = doctor.imageUrl != null &&
                                doctor.imageUrl!.isNotEmpty
                            ? '${ApiClient.baseUrl}${doctor.imageUrl}'
                            : null;

                        return NeumorphicCard(
                          padding: 14,
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 26,
                                backgroundColor: AppTheme.accentGreen
                                    .withValues(alpha: 0.2),
                                backgroundImage: imageUrl != null
                                    ? NetworkImage(imageUrl)
                                    : null,
                                child: imageUrl == null
                                    ? const Icon(
                                        Icons.person,
                                        color: AppTheme.primaryGreen,
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      doctor.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      doctor.displaySpecialty,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: (activeChamber != null
                                          ? AppTheme.primaryGreen
                                          : AppTheme.textSecondary)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  statusText,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: activeChamber != null
                                        ? AppTheme.primaryGreen
                                        : AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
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

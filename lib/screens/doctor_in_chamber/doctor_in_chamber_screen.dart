import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  ChamberLocation _selectedLocation = ChamberLocation.singur;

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

  @override
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, doctorProvider);
    final doctorsAsync = ref.watch(doctorProvider);
    final chamberMap = ref.watch(doctorInChamberProvider);
    final doctorNotifier = ref.read(doctorProvider.notifier);

    final singurCount =
        chamberMap.values.where((v) => v == ChamberLocation.singur).length;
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
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _selectedLocation == ChamberLocation.singur
                            ? AppTheme.primaryGreen
                            : Colors.transparent,
                        width: 2,
                      ),
                      boxShadow: _selectedLocation == ChamberLocation.singur
                          ? [
                              BoxShadow(
                                color: AppTheme.primaryGreen
                                    .withValues(alpha: 0.18),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                    child: AdminStatCard(
                      title: 'Singur',
                      value: singurCount.toString(),
                      icon: Icons.location_on_outlined,
                      iconColor: AppTheme.primaryGreen,
                      onTap: () => setState(
                        () => _selectedLocation = ChamberLocation.singur,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _selectedLocation == ChamberLocation.ratanpur
                            ? AppTheme.primaryGreen
                            : Colors.transparent,
                        width: 2,
                      ),
                      boxShadow: _selectedLocation == ChamberLocation.ratanpur
                          ? [
                              BoxShadow(
                                color: AppTheme.primaryGreen
                                    .withValues(alpha: 0.18),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                    child: AdminStatCard(
                      title: 'Ratanpur',
                      value: ratanpurCount.toString(),
                      icon: Icons.location_on_outlined,
                      iconColor: AppTheme.accentGreen,
                      onTap: () => setState(
                        () => _selectedLocation = ChamberLocation.ratanpur,
                      ),
                    ),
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
                                  : const Text(
                                      'Scroll to load more...',
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                            ),
                          );
                        }

                        final doctor = filtered[index];
                        final activeChamber = chamberMap[doctor.id];
                        final statusText =
                            activeChamber == ChamberLocation.singur
                                ? 'In Singur Chamber'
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

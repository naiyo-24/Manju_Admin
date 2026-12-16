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
  bool _onlyInChamber = false;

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
    final inChamberIds = ref.watch(doctorInChamberProvider);
    final doctorNotifier = ref.read(doctorProvider.notifier);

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
                  child: AdminStatCard(
                    title: 'Total Doctors',
                    value: doctorNotifier.totalCount?.toString() ??
                        doctorsAsync.maybeWhen(
                          data: (docs) => docs.length.toString(),
                          orElse: () => '-',
                        ),
                    icon: Icons.health_and_safety,
                    iconColor: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'In Chamber Now',
                    value: inChamberIds.length.toString(),
                    icon: Icons.meeting_room_outlined,
                    iconColor: Colors.teal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ClientSearchBar(
                    controller: _searchController,
                    query: _searchQuery,
                    hintText: 'Search doctors by name or specialty...',
                    onChanged: (v) => setState(() => _searchQuery = v),
                    onClear: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('In Chamber'),
                  selected: _onlyInChamber,
                  selectedColor: AppTheme.primaryGreen.withValues(alpha: 0.18),
                  checkmarkColor: AppTheme.primaryGreen,
                  onSelected: (v) => setState(() => _onlyInChamber = v),
                ),
              ],
            ),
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
                    if (_onlyInChamber && !inChamberIds.contains(d.id)) {
                      return false;
                    }
                    if (query.isEmpty) return true;
                    return d.name.toLowerCase().contains(query) ||
                        d.displaySpecialty.toLowerCase().contains(query) ||
                        d.specialtyKey.toLowerCase().contains(query);
                  }).toList();

                  if (filtered.isEmpty) {
                    return RefreshIndicator(
                      color: AppTheme.primaryGreen,
                      onRefresh: () => ref
                          .refresh(doctorProvider.future)
                          .then<void>((_) {}, onError: (_) {}),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 100),
                          Center(
                            child: Text(
                              _onlyInChamber
                                  ? 'No doctors currently marked in chamber.'
                                  : 'No doctors found.',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                              ),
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
                        final isInChamber = inChamberIds.contains(doctor.id);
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
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: (isInChamber
                                                ? AppTheme.primaryGreen
                                                : AppTheme.textSecondary)
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        isInChamber
                                            ? 'In Chamber'
                                            : 'Not in Chamber',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: isInChamber
                                              ? AppTheme.primaryGreen
                                              : AppTheme.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: isInChamber,
                                activeThumbColor: AppTheme.primaryGreen,
                                onChanged: (val) => ref
                                    .read(doctorInChamberProvider.notifier)
                                    .setInChamber(doctor.id, val),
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

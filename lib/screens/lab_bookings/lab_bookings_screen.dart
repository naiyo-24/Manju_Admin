import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';
import '../../widgets/error_feedback.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/neumorphic_card.dart';
import '../../models/lab_booking.dart';
import '../../providers/lab_booking_provider.dart';
import 'widgets/add_lab_booking_dialog.dart';
import 'widgets/lab_booking_details_dialog.dart';
import '../../widgets/neumorphic_loader.dart';
import '../../widgets/responsive_split_pane.dart';

class LabBookingsScreen extends ConsumerStatefulWidget {
  const LabBookingsScreen({super.key});

  @override
  ConsumerState<LabBookingsScreen> createState() => _LabBookingsScreenState();
}

class _LabBookingsScreenState extends ConsumerState<LabBookingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  LabBooking? _editingBooking;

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
      final notifier = ref.read(labBookingProvider.notifier);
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
      ref.read(labBookingProvider.notifier).searchLabBookings(value);
    });
  }

  /// Clears the active search query and immediately reloads all lab bookings.
  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _searchQuery = '');
    ref.read(labBookingProvider.notifier).searchLabBookings('');
  }

  @override
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, labBookingProvider);
    final labBookingsAsync = ref.watch(labBookingProvider);

    final isWide = ResponsiveSplitPane.isWide(context);

    return Scaffold(
      appBar: AdminAppBar(
        title: 'Lab Bookings',
        icon: Icons.science_outlined,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(labBookingProvider),
          ),
        ],
      ),
      floatingActionButton: (isWide && _editingBooking != null)
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => const AddLabBookingDialog(),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Booking'),
            ),
      body: ResponsiveSplitPane(
        sidePanel: _editingBooking != null
            ? AddLabBookingDialog(
                key: ValueKey(_editingBooking!.id),
                existingBooking: _editingBooking,
                embedded: true,
                onClose: () => setState(() => _editingBooking = null),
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
                    value: labBookingsAsync.maybeWhen(
                      data: (bookings) => bookings.length.toString(),
                      orElse: () => '...',
                    ), 
                    icon: Icons.science
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'Reports Ready', 
                    value: labBookingsAsync.maybeWhen(
                      data: (bookings) => bookings.where((b) => b.status.toUpperCase() == 'REPORT_READY').length.toString(),
                      orElse: () => '...',
                    ), 
                    icon: Icons.assignment_turned_in, 
                    iconColor: AppTheme.accentGreen
                  )
                ),
              ],
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Recent Lab Bookings', style: Theme.of(context).textTheme.titleLarge),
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
              child: labBookingsAsync.when(
                loading: () => const NeumorphicLoader(),
                error: (err, stack) => ErrorFallbackView(
                  message: 'Unable to load lab bookings.',
                  onRetry: () => ref.invalidate(labBookingProvider),
                ),
                data: (bookings) {
                  // Results come directly from the server (full list or search results).
                  if (bookings.isEmpty) {
                    if (_searchQuery.trim().isNotEmpty) {
                      return Center(
                        child: Text(
                          'No lab bookings found for "$_searchQuery"',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 16,
                          ),
                        ),
                      );
                    }
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.biotech, size: 80, color: AppTheme.textSecondary.withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          const Text('No lab bookings yet.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                        ],
                      ),
                    );
                  }
                  
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 500;
                      final notifier = ref.read(labBookingProvider.notifier);
                      final showLoadMore = notifier.hasMore;

                      return RefreshIndicator(
                        color: AppTheme.primaryGreen,
                        onRefresh: () async {
                          await ref
                              .refresh(labBookingProvider.future)
                              .then<void>((_) {}, onError: (_) {});
                        },
                        child: ListView.separated(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 88),
                        itemCount: bookings.length + (showLoadMore ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          if (index == bookings.length) {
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
                          final booking = bookings[index];
                          final patientName =
                              (booking.formDetails?['patient_name']
                                          ?.toString()
                                          .isNotEmpty ??
                                      false)
                                  ? booking.formDetails!['patient_name']
                                      .toString()
                                  : 'Unknown Patient';

                          final upperStatus = booking.status.toUpperCase();
                          final statusColor = upperStatus == 'REPORT_READY'
                              ? AppTheme.primaryGreen
                              : (upperStatus == 'AGENT_ASSIGNED'
                                  ? Colors.blue[700]!
                                  : AppTheme.pricePink);
                          final statusBgColor = upperStatus == 'REPORT_READY'
                              ? AppTheme.accentGreen.withValues(alpha: 0.2)
                              : (upperStatus == 'AGENT_ASSIGNED'
                                  ? Colors.blue.withValues(alpha: 0.2)
                                  : AppTheme.pricePink.withValues(alpha: 0.2));

                          final statusBadge = Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompact ? 10 : 12,
                              vertical: isCompact ? 4 : 6,
                            ),
                            decoration: BoxDecoration(
                              color: statusBgColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              booking.status.replaceAll('_', ' ').toUpperCase(),
                              style: TextStyle(
                                fontSize: isCompact ? 11 : 12,
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );

                          final editButton = IconButton(
                            icon: const Icon(
                              Icons.edit,
                              color: AppTheme.accentGreen,
                            ),
                            tooltip: 'Edit Booking',
                            onPressed: () {
                              if (isWide) {
                                setState(() => _editingBooking = booking);
                              } else {
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AddLabBookingDialog(
                                    existingBooking: booking,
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
                                builder: (ctx) =>
                                    LabBookingDetailsDialog(booking: booking),
                              );
                            },
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: isCompact ? 20 : 22,
                                  backgroundColor: AppTheme.accentGreen,
                                  child: Icon(
                                    Icons.science,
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
                                        DateFormat('MMM dd, yyyy')
                                            .format(booking.preferredDate),
                                        style: TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: isCompact ? 12 : 13,
                                        ),
                                      ),
                                      if (booking.displayNote != null) ...[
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
                                                  'Note: ${booking.displayNote!}',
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

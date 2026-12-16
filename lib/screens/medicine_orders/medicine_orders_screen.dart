import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/medicine_order.dart';
import '../../providers/medicine_order_alert_provider.dart';
import '../../providers/medicine_order_provider.dart';
import '../../themes/app_theme.dart';
import '../../widgets/error_feedback.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/neumorphic_card.dart';
import '../../widgets/neumorphic_loader.dart';
import '../../widgets/responsive_split_pane.dart';
import 'widgets/add_medicine_order_dialog.dart';
import 'widgets/medicine_order_details_dialog.dart';
import 'widgets/medicine_order_prescription_helper.dart';

class MedicineOrdersScreen extends ConsumerStatefulWidget {
  const MedicineOrdersScreen({super.key});

  @override
  ConsumerState<MedicineOrdersScreen> createState() =>
      _MedicineOrdersScreenState();
}

class _MedicineOrdersScreenState extends ConsumerState<MedicineOrdersScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _searchQuery = '';
  String? _selectedStatus;
  String? _acceptingOrderId;
  String? _downloadingOrderId;
  MedicineOrder? _editingOrder;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      ref
          .read(medicineOrderProvider.notifier)
          .searchOrders(query: value, status: _selectedStatus);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _searchQuery = '');
    ref
        .read(medicineOrderProvider.notifier)
        .searchOrders(query: '', status: _selectedStatus);
  }

  void _onStatusChanged(String value) {
    final status = value == 'ALL' ? null : value;
    setState(() => _selectedStatus = status);
    ref
        .read(medicineOrderProvider.notifier)
        .searchOrders(query: _searchQuery, status: status);
  }

  Future<void> _acceptOrder(MedicineOrder order) async {
    setState(() => _acceptingOrderId = order.id);
    ref.read(medicineOrderAlertProvider.notifier).stopBell();
    ref.read(medicineOrderAlertProvider.notifier).clearUnread();
    try {
      await ref.read(medicineOrderProvider.notifier).acceptOrder(order.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order accepted by you.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _acceptingOrderId = null);
    }
  }

  void _openOrderDetails(MedicineOrder order, String? currentAdminId) {
    if (ResponsiveSplitPane.isWide(context)) {
      setState(() => _editingOrder = order);
    } else {
      showDialog(
        context: context,
        builder: (_) => MedicineOrderDetailsDialog(
          order: order,
          currentAdminUserId: currentAdminId,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, medicineOrderProvider);
    final ordersAsync = ref.watch(medicineOrderProvider);
    final currentAdminId = ref.watch(currentAdminUserIdProvider).value;

    return Scaffold(
      appBar: AdminAppBar(
        title: 'Medicine Orders',
        icon: Icons.medication_outlined,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(medicineOrderProvider.notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => showDialog(
          context: context,
          builder: (_) => const AddMedicineOrderDialog(),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Medicine Order'),
      ),
      body: ResponsiveSplitPane(
        sidePanel: _editingOrder != null
            ? MedicineOrderDetailsDialog(
                order: _editingOrder!,
                currentAdminUserId: currentAdminId,
                embedded: true,
                onClose: () => setState(() => _editingOrder = null),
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
                    title: 'Total Orders',
                    value: ref.read(medicineOrderProvider.notifier).totalCount
                            ?.toString() ??
                        ordersAsync.maybeWhen(
                          data: (orders) => orders.length.toString(),
                          orElse: () => '...',
                        ),
                    icon: Icons.medication,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'Unclaimed',
                    value: ref
                            .read(medicineOrderProvider.notifier)
                            .unclaimedCount
                            ?.toString() ??
                        ordersAsync.maybeWhen(
                          data: (orders) => orders
                              .where(
                                (o) => o.adminId == null || o.adminId!.isEmpty,
                              )
                              .length
                              .toString(),
                          orElse: () => '...',
                        ),
                    icon: Icons.pending_actions,
                    iconColor: AppTheme.accentGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search by phone or patient name...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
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
                ),
                const SizedBox(width: 12),
                PopupMenuButton<String>(
                  tooltip: 'Filter by Status',
                  onSelected: _onStatusChanged,
                  itemBuilder: (_) => [
                    const PopupMenuItem<String>(
                      value: 'ALL',
                      child: Text('All Statuses'),
                    ),
                    ...MedicineOrder.allStatuses.map(
                      (s) => PopupMenuItem<String>(
                        value: s,
                        child: Text(MedicineOrder.formatStatus(s)),
                      ),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                      ),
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
                        Text(
                          _selectedStatus != null
                              ? MedicineOrder.formatStatus(_selectedStatus!)
                              : 'All',
                          style: const TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ordersAsync.when(
                loading: () => const NeumorphicLoader(),
                error: (err, _) => ErrorFallbackView(
                  message: 'Unable to load medicine orders.',
                  onRetry: () =>
                      ref.read(medicineOrderProvider.notifier).refresh(),
                ),
                data: (orders) {
                  if (orders.isEmpty) {
                    return Center(
                      child: Text(
                        _searchQuery.trim().isNotEmpty
                            ? 'No medicine orders found for "$_searchQuery".'
                            : 'No medicine orders yet.',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 16,
                        ),
                      ),
                    );
                  }

                  final notifier = ref.read(medicineOrderProvider.notifier);
                  final showLoadMore = notifier.hasMore;

                  return RefreshIndicator(
                    color: AppTheme.primaryGreen,
                    onRefresh: () =>
                        ref.read(medicineOrderProvider.notifier).refresh(),
                    child: ListView.separated(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 88),
                    itemCount: orders.length + (showLoadMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index == orders.length) {
                        return Center(
                          child: OutlinedButton.icon(
                            onPressed: notifier.isLoadingMore
                                ? null
                                : () async {
                                    await notifier.loadMore();
                                    if (mounted) setState(() {});
                                  },
                            icon: notifier.isLoadingMore
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.expand_more),
                            label: Text(
                              notifier.isLoadingMore
                                  ? 'Loading...'
                                  : 'Load More Orders',
                            ),
                          ),
                        );
                      }
                      final order = orders[index];
                      final isCancelled =
                          order.status.toUpperCase() == 'CANCELLED';
                      final isUnclaimed =
                          order.adminId == null || order.adminId!.isEmpty;
                      final isAcceptedByMe = !isUnclaimed &&
                          currentAdminId != null &&
                          order.adminId == currentAdminId;
                      final isLockedByOther = !isUnclaimed && !isAcceptedByMe;
                      final isAccepting = _acceptingOrderId == order.id;
                      final isDownloading = _downloadingOrderId == order.id;

                      return NeumorphicCard(
                        padding: 16,
                        onTap: () => _openOrderDetails(order, currentAdminId),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        order.displayPatientName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: AppTheme.primaryGreen,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${order.phone} • ${DateFormat('MMM dd, yyyy hh:mm a').format(order.createdAt)}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (isCancelled
                                            ? AppTheme.pricePink
                                            : AppTheme.accentGreen)
                                        .withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    MedicineOrder.formatStatus(order.status),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isCancelled
                                          ? AppTheme.pricePink
                                          : AppTheme.primaryGreen,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (order.totalAmount != null)
                                  Chip(
                                    label: Text(
                                      '₹${order.totalAmount!.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                if (isAcceptedByMe)
                                  const Chip(
                                    avatar: Icon(
                                      Icons.verified,
                                      size: 16,
                                      color: AppTheme.primaryGreen,
                                    ),
                                    label: Text(
                                      'Accepted by You',
                                      style: TextStyle(
                                        color: AppTheme.primaryGreen,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  )
                                else if (isLockedByOther)
                                  Chip(
                                    avatar: const Icon(
                                      Icons.lock,
                                      size: 16,
                                      color: AppTheme.pricePink,
                                    ),
                                    label: Text(
                                      'Accepted by ${order.acceptedByName ?? 'Another Admin'}',
                                      style: const TextStyle(
                                        color: AppTheme.pricePink,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                OutlinedButton.icon(
                                  onPressed: isDownloading
                                      ? null
                                      : () async {
                                          setState(
                                            () => _downloadingOrderId = order.id,
                                          );
                                          try {
                                            await viewOrDownloadMedicinePrescription(
                                              context: context,
                                              ref: ref,
                                              order: order,
                                            );
                                          } finally {
                                            if (mounted) {
                                              setState(
                                                () => _downloadingOrderId = null,
                                              );
                                            }
                                          }
                                        },
                                  icon: isDownloading
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.description, size: 16),
                                  label: const Text('Prescription'),
                                ),
                                if (isUnclaimed)
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.primaryGreen,
                                      foregroundColor: Colors.white,
                                      disabledBackgroundColor:
                                          Colors.grey.shade300,
                                      disabledForegroundColor:
                                          Colors.grey.shade600,
                                    ),
                                    onPressed: (isAccepting || isCancelled)
                                        ? null
                                        : () => _acceptOrder(order),
                                    icon: isAccepting
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Icon(
                                            isCancelled
                                                ? Icons.cancel_outlined
                                                : Icons.check_circle_outline,
                                            size: 16,
                                          ),
                                    label: const Text('Accept Order'),
                                  ),
                              ],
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
      ),
    );
  }
}

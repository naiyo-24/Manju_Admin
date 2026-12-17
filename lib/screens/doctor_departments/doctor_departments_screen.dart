import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/doctor_department.dart';
import '../../providers/doctor_department_provider.dart';
import '../../themes/app_theme.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/client_search_bar.dart';
import '../../widgets/error_feedback.dart';
import '../../widgets/neumorphic_card.dart';
import '../../widgets/neumorphic_loader.dart';
import '../../widgets/responsive_split_pane.dart';
import 'widgets/doctor_department_form_dialog.dart';

class DoctorDepartmentsScreen extends ConsumerStatefulWidget {
  const DoctorDepartmentsScreen({super.key});

  @override
  ConsumerState<DoctorDepartmentsScreen> createState() =>
      _DoctorDepartmentsScreenState();
}

class _DoctorDepartmentsScreenState
    extends ConsumerState<DoctorDepartmentsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  DoctorDepartment? _editingDepartment;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openEditForm(DoctorDepartment dept) {
    if (ResponsiveSplitPane.isWide(context)) {
      setState(() => _editingDepartment = dept);
    } else {
      showDialog(
        context: context,
        builder: (_) => DoctorDepartmentFormDialog(existing: dept),
      );
    }
  }

  void _showPreviewDialog(DoctorDepartment dept) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.accentGreen.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(dept.icon, color: AppTheme.primaryGreen, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                dept.name,
                style: const TextStyle(
                  color: AppTheme.primaryGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Key: ${dept.key}',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Icon: ${DoctorDepartment.labelForIconKey(dept.iconKey)}',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, doctorDepartmentProvider);
    final departmentsAsync = ref.watch(doctorDepartmentProvider);

    return Scaffold(
      appBar: AdminAppBar(
        title: 'Dr. Department',
        icon: Icons.medical_services_outlined,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(doctorDepartmentProvider.notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => showDialog(
          context: context,
          builder: (_) => const DoctorDepartmentFormDialog(),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Department'),
      ),
      body: ResponsiveSplitPane(
        sidePanel: _editingDepartment != null
            ? DoctorDepartmentFormDialog(
                existing: _editingDepartment!,
                embedded: true,
                onClose: () => setState(() => _editingDepartment = null),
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
                      title: 'Total Departments',
                      value: departmentsAsync.maybeWhen(
                        data: (list) => list.length.toString(),
                        orElse: () => '-',
                      ),
                      icon: Icons.medical_services_outlined,
                      iconColor: AppTheme.primaryGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClientSearchBar(
                controller: _searchController,
                query: _searchQuery,
                hintText: 'Search departments...',
                onChanged: (v) => setState(() => _searchQuery = v),
                onClear: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
              Expanded(
                child: departmentsAsync.when(
                  loading: () => const NeumorphicLoader(count: 4),
                  error: (err, _) => ErrorFallbackView(
                    message: 'Unable to load doctor departments.',
                    onRetry: () =>
                        ref.read(doctorDepartmentProvider.notifier).refresh(),
                  ),
                  data: (departments) {
                    final query = _searchQuery.trim().toLowerCase();
                    final filtered = query.isEmpty
                        ? departments
                        : departments
                            .where(
                              (d) =>
                                  d.name.toLowerCase().contains(query) ||
                                  d.key.toLowerCase().contains(query),
                            )
                            .toList();

                    if (departments.isEmpty) {
                      return RefreshIndicator(
                        color: AppTheme.primaryGreen,
                        onRefresh: () => ref
                            .read(doctorDepartmentProvider.notifier)
                            .refresh(),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 100),
                            Center(
                              child: Text(
                                'No departments registered yet. Tap "Add Department" to create one.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppTheme.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (filtered.isEmpty) {
                      return Center(
                        child: Text(
                          'No departments found for "$_searchQuery"',
                          style: const TextStyle(color: AppTheme.textSecondary),
                        ),
                      );
                    }

                    return RefreshIndicator(
                      color: AppTheme.primaryGreen,
                      onRefresh: () =>
                          ref.read(doctorDepartmentProvider.notifier).refresh(),
                      child: ListView.separated(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 88),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final dept = filtered[index];
                          return NeumorphicCard(
                            padding: 16,
                            onTap: () => _showPreviewDialog(dept),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentGreen
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    dept.icon,
                                    color: AppTheme.primaryGreen,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        dept.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${dept.key} • ${dept.isActive ? 'Active' : 'Inactive'}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: dept.isActive
                                              ? AppTheme.primaryGreen
                                              : AppTheme.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: AppTheme.primaryGreen,
                                  ),
                                  tooltip: 'Edit Department',
                                  onPressed: () => _openEditForm(dept),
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/outdoor_models.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import '../../../widgets/admin_app_bar.dart';
import '../../../widgets/admin_stat_card.dart';
import '../../../widgets/client_search_bar.dart';
import '../../../widgets/neumorphic_card.dart';
import '../../../widgets/neumorphic_loader.dart';
import '../../../widgets/responsive_split_pane.dart';
import 'widgets/outdoor_doctor_details_dialog.dart';
import 'widgets/outdoor_doctor_form_dialog.dart';

class OutdoorDoctorsScreen extends ConsumerStatefulWidget {
  final DisplayScope scope;

  const OutdoorDoctorsScreen({
    super.key,
    this.scope = DisplayScope.outdoor,
  });

  @override
  ConsumerState<OutdoorDoctorsScreen> createState() =>
      _OutdoorDoctorsScreenState();
}

class _OutdoorDoctorsScreenState extends ConsumerState<OutdoorDoctorsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  OutdoorDoctor? _editingDoctor;

  DisplayScope get scope => widget.scope;

  void _openEditForm(OutdoorDoctor doc) {
    if (ResponsiveSplitPane.isWide(context)) {
      setState(() => _editingDoctor = doc);
    } else {
      showDialog(
        context: context,
        builder: (_) => OutdoorDoctorFormDialog(
          existing: doc,
          scope: scope,
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String? _resolveUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('/') ? '${ApiClient.baseUrl}$url' : url;
  }

  @override
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, outdoorDoctorProvider(scope));
    final doctorsAsync = ref.watch(outdoorDoctorProvider(scope));

    return Scaffold(
      appBar: AdminAppBar(
        title: '${scope.screenTitle} • Doctors',
        icon: Icons.health_and_safety,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(outdoorDoctorProvider(scope).notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => showDialog(
          context: context,
          builder: (_) => OutdoorDoctorFormDialog(scope: scope),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Doctor'),
      ),
      body: ResponsiveSplitPane(
        sidePanel: _editingDoctor != null
            ? OutdoorDoctorFormDialog(
                existing: _editingDoctor!,
                scope: scope,
                embedded: true,
                onClose: () => setState(() => _editingDoctor = null),
              )
            : null,
        mainContent: Column(
          children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: AdminStatCard(
                    title: 'Total Doctors',
                    value: doctorsAsync.maybeWhen(
                      data: (list) => list.length.toString(),
                      orElse: () => '-',
                    ),
                    icon: Icons.health_and_safety,
                    iconColor: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'Active',
                    value: doctorsAsync.maybeWhen(
                      data: (list) =>
                          list.where((d) => d.isActive).length.toString(),
                      orElse: () => '-',
                    ),
                    icon: Icons.visibility,
                    iconColor: AppTheme.accentGreen,
                  ),
                ),
              ],
            ),
          ),
          ClientSearchBar(
            controller: _searchController,
            query: _searchQuery,
            hintText: 'Search doctors by name or department...',
            onChanged: (v) => setState(() => _searchQuery = v),
            onClear: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
          ),
          Expanded(
            child: doctorsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: NeumorphicLoader(count: 4),
              ),
              error: (err, _) => ErrorFallbackView(
                message: 'Unable to load ${scope.screenTitle.toLowerCase()} doctors.',
                onRetry: () =>
                    ref.read(outdoorDoctorProvider(scope).notifier).refresh(),
              ),
              data: (doctors) {
                final query = _searchQuery.trim().toLowerCase();
                final filteredDoctors = query.isEmpty
                    ? doctors
                    : doctors.where((d) {
                        return d.name.toLowerCase().contains(query) ||
                            d.nameEn.toLowerCase().contains(query) ||
                            (d.category?.title ?? '')
                                .toLowerCase()
                                .contains(query) ||
                            (d.category?.titleEn ?? '')
                                .toLowerCase()
                                .contains(query) ||
                            (d.specialty ?? '').toLowerCase().contains(query) ||
                            (d.specialtyEn ?? '')
                                .toLowerCase()
                                .contains(query);
                      }).toList();

                if (doctors.isEmpty) {
                  return const Center(
                    child: Text(
                      'No outdoor doctors added yet.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  );
                }

                if (filteredDoctors.isEmpty) {
                  return Center(
                    child: Text(
                      'No doctors found for "$_searchQuery"',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isCompact = constraints.maxWidth < 500;

                    return RefreshIndicator(
                      color: AppTheme.primaryGreen,
                      onRefresh: () => ref
                          .read(outdoorDoctorProvider(scope).notifier)
                          .refresh(),
                      child: ListView.separated(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                      itemCount: filteredDoctors.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final doc = filteredDoctors[index];
                        final photoUrl = _resolveUrl(doc.imageUrl);

                        return NeumorphicCard(
                          padding: isCompact ? 12 : 16,
                          onTap: () => showDialog(
                            context: context,
                            builder: (_) => OutdoorDoctorDetailsDialog(
                              doctor: doc,
                              scope: scope,
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: isCompact ? 22 : 26,
                                backgroundColor: AppTheme.primaryGreen
                                    .withValues(alpha: 0.1),
                                backgroundImage: photoUrl != null
                                    ? NetworkImage(photoUrl)
                                    : null,
                                child: photoUrl == null
                                    ? const Icon(
                                        Icons.person,
                                        color: AppTheme.primaryGreen,
                                      )
                                    : null,
                              ),
                              SizedBox(width: isCompact ? 12 : 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${doc.nameEn} (${doc.name})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: isCompact ? 14 : 16,
                                        color: AppTheme.primaryGreen,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    if ((doc.category?.titleEn ??
                                                doc.specialtyEn) !=
                                            null ||
                                        (doc.category?.title ??
                                                doc.specialty) !=
                                            null)
                                      Text(
                                        [
                                          doc.category?.titleEn ??
                                              doc.specialtyEn,
                                          doc.category?.title ?? doc.specialty,
                                        ]
                                            .where(
                                              (s) => s != null && s.isNotEmpty,
                                            )
                                            .join(' • '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: isCompact ? 12 : 13,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: AppTheme.accentGreen,
                                ),
                                tooltip: 'Edit Doctor',
                                onPressed: () => _openEditForm(doc),
                              ),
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
    );
  }
}

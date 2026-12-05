import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/admin_app_bar.dart';
import '../../../widgets/admin_stat_card.dart';
import '../../../widgets/neumorphic_card.dart';
import '../../../widgets/neumorphic_loader.dart';
import 'widgets/outdoor_doctor_details_dialog.dart';
import 'widgets/outdoor_doctor_form_dialog.dart';
import 'widgets/screen_type_badge.dart';

class OutdoorDoctorsScreen extends ConsumerWidget {
  final String sectionName;
  final bool isWaiting;

  const OutdoorDoctorsScreen({
    super.key,
    this.sectionName = 'Outdoor Screen',
    this.isWaiting = true,
  });

  String? _resolveUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('/') ? '${ApiClient.baseUrl}$url' : url;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doctorsAsync = ref.watch(outdoorDoctorProvider(isWaiting));

    return Scaffold(
      appBar: AdminAppBar(
        title: '$sectionName • Doctors',
        icon: Icons.health_and_safety,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(outdoorDoctorProvider(isWaiting).notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => showDialog(
          context: context,
          builder: (_) => OutdoorDoctorFormDialog(defaultIsWaiting: isWaiting),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Doctor'),
      ),
      body: Column(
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
          Expanded(
            child: doctorsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: NeumorphicLoader(count: 4),
              ),
              error: (err, _) => Center(
                child: Text(
                  'Error: $err',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
              data: (doctors) {
                if (doctors.isEmpty) {
                  return const Center(
                    child: Text(
                      'No outdoor doctors added yet.',
                      style: TextStyle(color: AppTheme.textSecondary),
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
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                      itemCount: doctors.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final doc = doctors[index];
                        final photoUrl = _resolveUrl(doc.imageUrl);

                        return NeumorphicCard(
                          padding: isCompact ? 12 : 16,
                          onTap: () => showDialog(
                            context: context,
                            builder: (_) =>
                                OutdoorDoctorDetailsDialog(doctor: doc),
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
                                    Text(
                                      '${doc.specialtyEn} • ${doc.specialty}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: isCompact ? 12 : 13,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    ScreenTypeBadge(isWaiting: doc.isWaiting),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: AppTheme.accentGreen,
                                ),
                                tooltip: 'Edit Doctor',
                                onPressed: () => showDialog(
                                  context: context,
                                  builder: (_) => OutdoorDoctorFormDialog(
                                    existing: doc,
                                    defaultIsWaiting: isWaiting,
                                  ),
                                ),
                              ),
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
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/outdoor_models.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/admin_app_bar.dart';
import '../../../widgets/admin_stat_card.dart';
import '../../../widgets/neumorphic_card.dart';
import '../../../widgets/neumorphic_loader.dart';
import 'widgets/outdoor_category_form_dialog.dart';
import 'widgets/outdoor_media_widgets.dart';
import 'widgets/screen_type_badge.dart';

class OutdoorCategoriesScreen extends ConsumerWidget {
  final String sectionName;
  final bool isWaiting;

  const OutdoorCategoriesScreen({
    super.key,
    this.sectionName = 'Outdoor Screen',
    this.isWaiting = true,
  });

  void _showDetails(
    BuildContext context,
    WidgetRef ref,
    OutdoorCategory category,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          category.titleEn?.isNotEmpty == true
              ? category.titleEn!
              : category.title,
          style: const TextStyle(
            color: AppTheme.primaryGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (category.imageUrl != null || category.videoUrl != null) ...[
              OutdoorMediaPreview(
                imageUrl: category.imageUrl,
                videoUrl: category.videoUrl,
                fallbackIcon: Icons.apartment,
                size: 64,
              ),
              const SizedBox(height: 12),
            ],
            Text('Bengali Title: ${category.title}'),
            const SizedBox(height: 8),
            Text('English Title: ${category.titleEn ?? "-"}'),
            const Divider(height: 20),
            Text(
              'Screen: ${category.isWaiting ? "Indoor" : "Outdoor"} • Active: ${category.isActive ? "Yes" : "No"} • Order: ${category.sortOrder}',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDelete(context, ref, category);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppTheme.pricePink),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              showDialog(
                context: context,
                builder: (_) => OutdoorCategoryFormDialog(
                  existing: category,
                  defaultIsWaiting: isWaiting,
                ),
              );
            },
            child: const Text('Edit'),
          ),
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

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    OutdoorCategory category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        title: const Text('Delete Department?'),
        content: Text('Delete "${category.titleEn ?? category.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.pricePink,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref
          .read(outdoorCategoryProvider(isWaiting).notifier)
          .deleteCategory(category.id);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(outdoorCategoryProvider(isWaiting));

    return Scaffold(
      appBar: AdminAppBar(
        title: '$sectionName • Department',
        icon: Icons.apartment,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(outdoorCategoryProvider(isWaiting).notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => showDialog(
          context: context,
          builder: (_) =>
              OutdoorCategoryFormDialog(defaultIsWaiting: isWaiting),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Department'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: AdminStatCard(
                    title: 'Total Departments',
                    value: categoriesAsync.maybeWhen(
                      data: (list) => list.length.toString(),
                      orElse: () => '-',
                    ),
                    icon: Icons.apartment,
                    iconColor: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'Active',
                    value: categoriesAsync.maybeWhen(
                      data: (list) =>
                          list.where((c) => c.isActive).length.toString(),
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
            child: categoriesAsync.when(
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
              data: (categories) {
                if (categories.isEmpty) {
                  return const Center(
                    child: Text(
                      'No departments added yet.',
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
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final cat = categories[index];

                        return NeumorphicCard(
                          padding: isCompact ? 12 : 16,
                          onTap: () => _showDetails(context, ref, cat),
                          child: Row(
                            children: [
                              OutdoorMediaPreview(
                                imageUrl: cat.imageUrl,
                                videoUrl: cat.videoUrl,
                                fallbackIcon: Icons.apartment,
                                size: isCompact ? 42 : 48,
                              ),
                              SizedBox(width: isCompact ? 12 : 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat.titleEn?.isNotEmpty == true
                                          ? '${cat.titleEn} (${cat.title})'
                                          : cat.title,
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
                                      'Order: ${cat.sortOrder} • ${cat.isActive ? "Active" : "Inactive"}',
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: isCompact ? 12 : 13,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    ScreenTypeBadge(isWaiting: cat.isWaiting),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: AppTheme.accentGreen,
                                ),
                                tooltip: 'Edit Department',
                                onPressed: () => showDialog(
                                  context: context,
                                  builder: (_) => OutdoorCategoryFormDialog(
                                    existing: cat,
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

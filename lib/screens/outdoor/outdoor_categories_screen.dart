import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/outdoor_models.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import '../../../widgets/admin_app_bar.dart';
import '../../../widgets/admin_stat_card.dart';
import '../../../widgets/client_search_bar.dart';
import '../../../widgets/neumorphic_card.dart';
import '../../../widgets/neumorphic_loader.dart';
import 'widgets/outdoor_category_form_dialog.dart';
import 'widgets/outdoor_media_widgets.dart';

class OutdoorCategoriesScreen extends ConsumerStatefulWidget {
  final DisplayScope scope;

  const OutdoorCategoriesScreen({
    super.key,
    this.scope = DisplayScope.outdoor,
  });

  @override
  ConsumerState<OutdoorCategoriesScreen> createState() =>
      _OutdoorCategoriesScreenState();
}

class _OutdoorCategoriesScreenState
    extends ConsumerState<OutdoorCategoriesScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  DisplayScope get scope => widget.scope;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showDetails(
    BuildContext context,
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
              'Screen: ${scope.screenTitle} • Active: ${category.isActive ? "Yes" : "No"} • Order: ${category.sortOrder}',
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
                  scope: scope,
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
          .read(outdoorCategoryProvider(scope).notifier)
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
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, outdoorCategoryProvider(scope));
    final categoriesAsync = ref.watch(outdoorCategoryProvider(scope));

    return Scaffold(
      appBar: AdminAppBar(
        title: '${scope.screenTitle} • Department',
        icon: Icons.apartment,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(outdoorCategoryProvider(scope).notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => showDialog(
          context: context,
          builder: (_) => OutdoorCategoryFormDialog(scope: scope),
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
            child: categoriesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: NeumorphicLoader(count: 4),
              ),
              error: (err, _) => ErrorFallbackView(
                message: 'Unable to load departments.',
                onRetry: () =>
                    ref.read(outdoorCategoryProvider(scope).notifier).refresh(),
              ),
              data: (categories) {
                final query = _searchQuery.trim().toLowerCase();
                final filteredCategories = query.isEmpty
                    ? categories
                    : categories.where((c) {
                        return c.title.toLowerCase().contains(query) ||
                            (c.titleEn ?? '').toLowerCase().contains(query);
                      }).toList();

                if (categories.isEmpty) {
                  return const Center(
                    child: Text(
                      'No departments added yet.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  );
                }

                if (filteredCategories.isEmpty) {
                  return Center(
                    child: Text(
                      'No departments found for "$_searchQuery"',
                      style: const TextStyle(color: AppTheme.textSecondary),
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
                      itemCount: filteredCategories.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final cat = filteredCategories[index];

                        return NeumorphicCard(
                          padding: isCompact ? 12 : 16,
                          onTap: () => _showDetails(context, cat),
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
                                    scope: scope,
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

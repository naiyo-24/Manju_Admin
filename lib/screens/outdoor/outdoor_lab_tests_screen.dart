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
import 'widgets/outdoor_lab_test_form_dialog.dart';
import 'widgets/outdoor_media_widgets.dart';

class OutdoorLabTestsScreen extends ConsumerStatefulWidget {
  final DisplayScope scope;

  const OutdoorLabTestsScreen({
    super.key,
    this.scope = DisplayScope.outdoor,
  });

  @override
  ConsumerState<OutdoorLabTestsScreen> createState() =>
      _OutdoorLabTestsScreenState();
}

class _OutdoorLabTestsScreenState extends ConsumerState<OutdoorLabTestsScreen> {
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
    OutdoorLabTest test,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          test.nameEn.isNotEmpty ? test.nameEn : test.name,
          style: const TextStyle(
            color: AppTheme.primaryGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (test.imageUrl != null || test.videoUrl != null) ...[
                OutdoorMediaPreview(
                  imageUrl: test.imageUrl,
                  videoUrl: test.videoUrl,
                  fallbackIcon: Icons.biotech,
                  size: 64,
                ),
                const SizedBox(height: 12),
              ],
              Text('Bengali Name: ${test.name}'),
              if (test.description != null && test.description!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Bengali Desc: ${test.description}'),
                ),
              const Divider(height: 20),
              Text('English Name: ${test.nameEn}'),
              if (test.descriptionEn != null && test.descriptionEn!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('English Desc: ${test.descriptionEn}'),
                ),
              const Divider(height: 20),
              Text(
                'Screen: ${scope.screenTitle} • Active: ${test.isActive ? "Yes" : "No"} • Order: ${test.sortOrder}',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDelete(context, ref, test);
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
                builder: (_) => OutdoorLabTestFormDialog(
                  existing: test,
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
    OutdoorLabTest test,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        title: const Text('Delete Lab Test?'),
        content: Text('Delete "${test.nameEn}"?'),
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
          .read(outdoorLabTestProvider(scope).notifier)
          .deleteLabTest(test.id);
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
    listenForAsyncError(context, ref, outdoorLabTestProvider(scope));
    final testsAsync = ref.watch(outdoorLabTestProvider(scope));

    return Scaffold(
      appBar: AdminAppBar(
        title: '${scope.screenTitle} • Lab Tests',
        icon: Icons.biotech,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(outdoorLabTestProvider(scope).notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => showDialog(
          context: context,
          builder: (_) => OutdoorLabTestFormDialog(scope: scope),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Lab Test'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: AdminStatCard(
                    title: 'Total Lab Tests',
                    value: testsAsync.maybeWhen(
                      data: (list) => list.length.toString(),
                      orElse: () => '-',
                    ),
                    icon: Icons.biotech,
                    iconColor: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'Active',
                    value: testsAsync.maybeWhen(
                      data: (list) =>
                          list.where((t) => t.isActive).length.toString(),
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
            hintText: 'Search lab tests...',
            onChanged: (v) => setState(() => _searchQuery = v),
            onClear: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
          ),
          Expanded(
            child: testsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: NeumorphicLoader(count: 4),
              ),
              error: (err, _) => ErrorFallbackView(
                message:
                    'Unable to load ${scope.screenTitle.toLowerCase()} lab tests.',
                onRetry: () =>
                    ref.read(outdoorLabTestProvider(scope).notifier).refresh(),
              ),
              data: (tests) {
                final query = _searchQuery.trim().toLowerCase();
                final filteredTests = query.isEmpty
                    ? tests
                    : tests.where((t) {
                        return t.name.toLowerCase().contains(query) ||
                            t.nameEn.toLowerCase().contains(query) ||
                            (t.description ?? '').toLowerCase().contains(query) ||
                            (t.descriptionEn ?? '')
                                .toLowerCase()
                                .contains(query);
                      }).toList();

                if (tests.isEmpty) {
                  return const Center(
                    child: Text(
                      'No outdoor lab tests added yet.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  );
                }

                if (filteredTests.isEmpty) {
                  return Center(
                    child: Text(
                      'No lab tests found for "$_searchQuery"',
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
                      itemCount: filteredTests.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final test = filteredTests[index];

                        return NeumorphicCard(
                          padding: isCompact ? 12 : 16,
                          onTap: () => _showDetails(context, test),
                          child: Row(
                            children: [
                              OutdoorMediaPreview(
                                imageUrl: test.imageUrl,
                                videoUrl: test.videoUrl,
                                fallbackIcon: Icons.biotech,
                                size: isCompact ? 42 : 48,
                              ),
                              SizedBox(width: isCompact ? 12 : 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${test.nameEn} (${test.name})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: isCompact ? 14 : 16,
                                        color: AppTheme.primaryGreen,
                                      ),
                                    ),
                                    if (test.descriptionEn != null &&
                                        test.descriptionEn!.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        test.descriptionEn!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: isCompact ? 12 : 13,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: AppTheme.accentGreen,
                                ),
                                tooltip: 'Edit Lab Test',
                                onPressed: () => showDialog(
                                  context: context,
                                  builder: (_) => OutdoorLabTestFormDialog(
                                    existing: test,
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
